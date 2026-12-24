local common = require("common")
local shell = common.shell
local check = common.check
local cwd = common.cwd
local home = os.getenv("HOME")

local function projects_root()
  local root = os.getenv("PROJECTS_DIRECTORY") or (home .. "/Documents/Projects")
  return (root:gsub("^~", home):gsub("/+$", ""))
end

local project_sessions_store = home .. "/Library/Caches/rex-project-sessions.json"

local function open_project_sessions()
  local live, by_label = {}, {}
  for _, session in ipairs(check(rex.call("session.list", {})).sessions or {}) do
    live[session.session_id] = true
    by_label[session.label] = session.session_id
  end
  local open = {}
  for dir, session_id in pairs(common.read_json(project_sessions_store)) do
    if live[session_id] then open[dir] = session_id end
  end
  return open, by_label, common.project_tabs()
end

local function project_items(root, open, by_label, tabs)
  local r = check(rex.exec({
    "find", root, "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-not", "-name", ".*", "-print0",
  }))
  if not r.ok then error("cannot list " .. root .. ": " .. r.stderr, 0) end
  local items = {}
  for path in r.stdout:gmatch("[^%z]+") do
    local name = path:match("([^/]+)$")
    items[#items + 1] = {
      id = path,
      title = name,
      icon = "folder",
      detail = (tabs[name] or open[path] or by_label[name]) and "open" or nil,
    }
  end
  table.sort(items, function(a, b)
    if (a.detail ~= nil) ~= (b.detail ~= nil) then return a.detail ~= nil end
    return a.title:lower() < b.title:lower()
  end)
  return items
end

local function trim(text)
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function try(argv, opts)
  opts = opts or {}
  opts.env = common.shell_env()
  local r, err = rex.exec(argv, opts)
  if r == nil then return nil, argv[1] .. ": " .. tostring(err) end
  if r.ok then return r.stdout end
  local message = trim(r.stderr)
  if message == "" then message = trim(r.stdout) end
  if r.timed_out then message = "timed out" end
  return nil, argv[1] .. " failed: " .. message
end

local function run(argv, opts)
  local out, err = try(argv, opts)
  if out == nil then error(err, 0) end
  return out
end

local function answered(value, why, detail)
  if value ~= nil then return value end
  if why == "cancelled" or why == "timeout" then return nil end
  error("no answer: " .. tostring(why) .. (detail and (" " .. detail) or ""), 0)
end

local function open_project(dir, open, by_label, tabs)
  local name = dir:match("([^/]+)$")
  local session_id = open[dir] or by_label[name]
  if tabs[name] ~= nil then
    common.activate_tab(tabs[name])
    session_id = tabs[name].view.session_id
  end
  if session_id == nil then
    local session = check(rex.call("session.create", {
      label = name,
      initial_windows = {
        { layout = rex.layout.block{ flavor = shell, options = { cwd = dir } } },
      },
    }))
    session_id = session.session_id
  end

  open[dir] = session_id
  common.write_json(project_sessions_store, open)
  rex.client.queue("session.select", { session_id = session_id })
  return session_id
end

local function github_targets()
  local login = trim(run({ "gh", "api", "user", "--jq", ".login" }, { timeout = 20 }))
  local targets = { { provider = "github", path = login } }
  local items = { { id = "1", title = login, subtitle = "github.com", icon = "person" } }
  local orgs = try({ "gh", "api", "user/orgs", "--paginate", "--jq", ".[].login" }, { timeout = 20 }) or ""
  for org in orgs:gmatch("[^\n]+") do
    targets[#targets + 1] = { provider = "github", path = org }
    items[#items + 1] = { id = tostring(#targets), title = org, subtitle = "github.com", icon = "globe" }
  end
  return targets, items
end

local function gitlab_targets()
  local status = check(rex.exec({ "glab", "auth", "status" }, { timeout = 30, env = common.shell_env() }))
  local targets, items = {}, {}
  for host, user in (status.stdout .. status.stderr):gmatch("Logged in to (%S+) as (%S+)") do
    targets[#targets + 1] = { provider = "gitlab", host = host, path = user }
    items[#items + 1] = { id = tostring(#targets), title = user, subtitle = host, icon = "person" }
    local groups = try({
      "glab", "api", "--hostname", host, "groups?min_access_level=30&per_page=100&order_by=path",
    }, { timeout = 20 })
    for _, group in ipairs(groups and rex.json.decode(groups) or {}) do
      targets[#targets + 1] = { provider = "gitlab", host = host, path = group.full_path, namespace_id = group.id }
      items[#items + 1] = { id = tostring(#targets), title = group.full_path, subtitle = host, icon = "globe" }
    end
  end
  if #targets == 0 then error("glab is not logged in to any GitLab host", 0) end
  return targets, items
end

local function create_remote(dir, name, target, visibility, push)
  if target.provider == "github" then
    local argv = {
      "gh", "repo", "create", target.path .. "/" .. name,
      "--" .. visibility, "--source", dir, "--remote", "origin",
    }
    if push then argv[#argv + 1] = "--push" end
    return try(argv, { timeout = 120 })
  end

  local argv = {
    "glab", "api", "--hostname", target.host, "--method", "POST", "projects",
    "-f", "name=" .. name, "-f", "path=" .. name, "-f", "visibility=" .. visibility,
  }
  if target.namespace_id ~= nil then
    argv[#argv + 1] = "-F"
    argv[#argv + 1] = "namespace_id=" .. tostring(target.namespace_id)
  end
  local created, err = try(argv, { timeout = 60 })
  if created == nil then return nil, err end
  local url = (rex.json.decode(created) or {}).http_url_to_repo
  if url == nil then return nil, "GitLab returned no repository URL" end
  local added, add_err = try({ "git", "remote", "add", "origin", url }, { cwd = dir })
  if added == nil then return nil, add_err end
  if push then return try({ "git", "push", "--set-upstream", "origin", "HEAD" }, { cwd = dir, timeout = 120 }) end
  return added
end

local function create_project(name)
  if name == nil then
    name = answered(rex.ui.input{
      title = "New project",
      placeholder = "project-name",
      confirm = "Create project",
    })
    if name == nil then return end
  end
  name = trim(name)
  if name == "" or name:find("/", 1, true) or name:match("^%.") then
    error("invalid project name: " .. name, 0)
  end

  local dir = projects_root() .. "/" .. name
  if check(rex.exec({ "test", "-e", dir })).ok then error(dir .. " already exists", 0) end

  local provider = answered(rex.ui.pick{
    title = "Remote for " .. name,
    placeholder = "Filter remotes",
    items = {
      { id = "none", title = "Local only", subtitle = "git init without a remote", icon = "folder" },
      { id = "github", title = "GitHub", subtitle = "Create the repository with gh", icon = "globe" },
      { id = "gitlab", title = "GitLab", subtitle = "Create the repository with glab", icon = "globe" },
    },
  })
  if provider == nil then return end

  local target, visibility
  if provider ~= "none" then
    local targets, items
    if provider == "github" then
      targets, items = github_targets()
    else
      targets, items = gitlab_targets()
    end
    local choice = answered(rex.ui.pick{
      title = "Owner of " .. name,
      placeholder = "Filter owners",
      items = items,
    })
    if choice == nil then return end
    target = targets[tonumber(choice)]

    local levels = { { id = "private", title = "Private", icon = "person" } }
    if provider == "gitlab" then
      levels[#levels + 1] = { id = "internal", title = "Internal", icon = "server" }
    end
    levels[#levels + 1] = { id = "public", title = "Public", icon = "globe" }
    visibility = answered(rex.ui.pick{
      title = "Visibility of " .. target.path .. "/" .. name,
      items = levels,
    })
    if visibility == nil then return end
  end

  local extras = {
    { id = "readme", title = "README.md", subtitle = "Start with a README", icon = "document", selected = true },
    { id = "commit", title = "Initial commit", subtitle = "chore: initial commit", icon = "branch", selected = true },
  }
  if target ~= nil then
    extras[#extras + 1] = {
      id = "push", title = "Push", subtitle = "Push the initial commit to origin", icon = "link", selected = true,
    }
  end
  local chosen = answered(rex.ui.pick{
    title = "Set up " .. name,
    multiple = true,
    confirm = "Create project",
    items = extras,
  })
  if chosen == nil then return end
  local want = {}
  for _, id in ipairs(chosen) do want[id] = true end

  run({ "mkdir", "-p", dir })
  run({ "git", "init" }, { cwd = dir })
  if want.readme then
    local f = io.open(dir .. "/README.md", "w")
    if f == nil then error("cannot write " .. dir .. "/README.md", 0) end
    f:write("# " .. name .. "\n")
    f:close()
  end

  local problem
  local committed = false
  if want.commit then
    local _, err = try({ "git", "add", "--all" }, { cwd = dir })
    if err == nil then
      _, err = try({ "git", "commit", "--allow-empty", "--message", "chore: initial commit" }, { cwd = dir, timeout = 120 })
    end
    committed = err == nil
    problem = err
  end
  if target ~= nil and problem == nil then
    local _, err = create_remote(dir, name, target, visibility, want.push and committed)
    problem = err
  end

  local open, by_label, tabs = open_project_sessions()
  local session_id = open_project(dir, open, by_label, tabs)
  if problem ~= nil then error(problem .. " (project created at " .. dir .. ")", 0) end
  return { project = dir, session_id = session_id, remote = target and (target.host or "github.com") .. "/" .. target.path .. "/" .. name or nil }
end

rex.action{
  name = "go_to_project",
  title = "Go to Project…",
  description = "Pick a project and switch to the session that has a tab for it, creating the session when the project has none. A name that matches no project starts a new one.",
  category = "Projects",
  keywords = "projects directory folder session",
  run = function(ctx, args)
    if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and the projects are here", 0) end
    local root = projects_root()
    local open, by_label, tabs = open_project_sessions()
    local dir = answered(rex.ui.pick{
      title = "Go to project",
      placeholder = "Filter projects, or type a new name",
      items = project_items(root, open, by_label, tabs),
      allow_other = true,
    })
    if dir == nil then return end
    if type(dir) == "table" then return create_project(dir.text) end

    return { project = dir, session_id = open_project(dir, open, by_label, tabs) }
  end,
}

rex.action{
  name = "new_project",
  title = "New Project…",
  description = "Create a project directory with a git repository, optionally create its origin on GitHub or GitLab, and open it in a new session.",
  category = "Projects",
  keywords = "projects create init git github gitlab repository remote",
  args = { name = "string?" },
  run = function(ctx, args)
    if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and the projects are here", 0) end
    return create_project(args.name)
  end,
}

rex.action{
  name = "claude_split",
  title = "Open Claude Code on the Left",
  description = "Split the focused pane and start Claude Code on its left in the same directory.",
  category = "Projects",
  keywords = "claude agent ai",
  run = function(ctx, args)
    if ctx.block_id == nil then error("no focused pane", 0) end
    check(rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side = "before",
      focus = true,
      layout = rex.layout.block{
        flavor = shell,
        options = { cwd = cwd(ctx), command = { "claude" } },
      },
    })
  end,
}
