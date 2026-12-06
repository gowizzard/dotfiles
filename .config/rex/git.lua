local common = require("common")
local check = common.check
local cwd = common.cwd

local function git(dir, ...)
  local r = check(rex.exec({ "git", ... }, { cwd = dir }))
  if not r.ok then return nil end
  return (r.stdout:gsub("%s+$", ""))
end

rex.action{
  name = "lazygit_float",
  title = "Open lazygit in a Floating Pane",
  description = "Open lazygit for the focused pane's repository in a floating pane.",
  category = "Projects",
  keywords = "git lazygit float floating popup",
  run = function(ctx, args)
    local dir = cwd(ctx)
    if dir == nil then error("the pane has not reported its directory", 0) end
    if git(dir, "rev-parse", "--git-dir") == nil then error("not a git repository: " .. dir, 0) end
    local layer = check(rex.session.new_layer{
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      focus = true,
      layout = rex.layout.block{
        flavor = common.shell,
        label = "lazygit",
        options = { cwd = dir, command = { "lazygit" } },
      },
    })
    return { layer_id = layer.layer_id, directory = dir }
  end,
}

local function web_url(remote)
  local host, path
  local rest = remote:match("^%a[%w+.-]*://(.+)$")
  if rest ~= nil then
    local authority
    authority, path = rest:match("^([^/]+)/(.+)$")
    if authority == nil then return nil end
    host = authority:gsub("^.*@", ""):gsub(":%d+$", "")
  else
    host, path = remote:match("^[%w%.%-]+@([^:]+):(.+)$")
  end
  if host == nil or path == nil then return nil end
  return "https://" .. host .. "/" .. path:gsub("%.git$", "")
end

rex.action{
  name = "open_remote",
  title = "Open Repository in Browser",
  description = "Open the origin remote of the focused pane's repository in the browser.",
  category = "Projects",
  keywords = "git github gitlab browser remote",
  run = function(ctx, args)
    local dir = cwd(ctx)
    if dir == nil then error("the pane has not reported its directory", 0) end
    local remote = git(dir, "remote", "get-url", "origin")
    if remote == nil then error("no origin remote in " .. dir, 0) end
    local url = web_url(remote)
    if url == nil then error("unsupported remote: " .. remote, 0) end
    check(rex.exec({ "open", url }))
    return { url = url }
  end,
}
