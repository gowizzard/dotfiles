local common = require("common")
local check = common.check
local shell = common.shell

local home = os.getenv("HOME")
local ssh_dir = home .. "/.ssh"
local keep_open_ms = 30000

local list_files = [[IFS=; for f in $1; do [ -f "$f" ] && printf '%s\n' "$f"; done; true]]

local function included_files(pattern)
  if pattern:sub(1, 2) == "~/" then
    pattern = home .. pattern:sub(2)
  elseif pattern:sub(1, 1) ~= "/" then
    pattern = ssh_dir .. "/" .. pattern
  end
  local r = rex.exec({ "/bin/sh", "-c", list_files, "ssh-include", pattern })
  local files = {}
  if r == nil or not r.ok then return files end
  for file in r.stdout:gmatch("[^\n]+") do files[#files + 1] = file end
  return files
end

local function words(value)
  local list = {}
  for word in value:gmatch("%S+") do list[#list + 1] = (word:gsub('^"(.*)"$', "%1")) end
  return list
end

local function parse(file, hosts, seen)
  if seen[file] then return end
  seen[file] = true
  local f = io.open(file, "r")
  if f == nil then return end
  local source = file:match("([^/]+)$")
  local current = {}
  for line in f:lines() do
    local key, value = line:match("^%s*(%a+)%s*=?%s*(.-)%s*$")
    key = key and key:lower()
    if key == nil or value == "" then
    elseif key == "include" then
      for _, pattern in ipairs(words(value)) do
        for _, included in ipairs(included_files(pattern)) do parse(included, hosts, seen) end
      end
    elseif key == "host" then
      current = {}
      for _, alias in ipairs(words(value)) do
        if not alias:find("[*?!]") and alias:sub(1, 1) ~= "-" and hosts.by_alias[alias] == nil then
          local host = { alias = alias, source = source }
          hosts.by_alias[alias] = host
          hosts.list[#hosts.list + 1] = host
          current[#current + 1] = host
        end
      end
    elseif key == "match" then
      current = {}
    elseif key == "hostname" or key == "user" then
      for _, host in ipairs(current) do
        if host[key] == nil then host[key] = words(value)[1] end
      end
    end
  end
  f:close()
end

local function host_items()
  local hosts = { list = {}, by_alias = {} }
  parse(ssh_dir .. "/config", hosts, {})
  table.sort(hosts.list, function(a, b) return a.alias:lower() < b.alias:lower() end)
  local items = {}
  for _, host in ipairs(hosts.list) do
    local address = host.hostname ~= host.alias and host.hostname or nil
    local subtitle = address
    if host.user ~= nil then subtitle = host.user .. "@" .. (address or host.alias) end
    items[#items + 1] = {
      id = host.alias,
      title = host.alias,
      subtitle = subtitle,
      detail = host.source ~= "config" and host.source or nil,
    }
  end
  return items
end

local function answered(value, why, detail)
  if value ~= nil then return value end
  if why == "cancelled" or why == "timeout" then return nil end
  error("no answer: " .. tostring(why) .. (detail and (" " .. detail) or ""), 0)
end

local function terminal(host)
  return rex.layout.block{
    flavor = shell,
    options = {
      cwd = home,
      command = { "ssh", host },
      exit = { quick_exit_threshold_ms = keep_open_ms },
    },
  }
end

local open = {}

function open.tab(ctx, host)
  local window = check(rex.session.new_window{ focus = true, layout = terminal(host) })
  return { host = host, window_id = window.window_id }
end

function open.split(ctx, host)
  if ctx.block_id == nil then error("no focused pane", 0) end
  check(rex.session.new_split{
    anchor_id = ctx.block_id,
    direction = "horizontal",
    side = "after",
    focus = true,
    layout = terminal(host),
  })
  return { host = host }
end

function open.session(ctx, host)
  local session_id = check(rex.call("session.create", {
    label = (host:gsub("^.*@", "")),
    initial_windows = { { layout = terminal(host) } },
  })).session_id
  rex.client.queue("session.select", { session_id = session_id })
  return { host = host, session_id = session_id }
end

local function connect(ctx, args, target)
  if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and the ssh configuration is here", 0) end
  local host = args.host
  if host == nil or host == "" then
    host = answered(rex.ui.pick{
      title = "Connect to SSH host",
      placeholder = "Filter hosts, or type user@host",
      items = host_items(),
      allow_other = true,
    })
  end
  if host == nil then return end
  if type(host) == "table" then host = host.text end
  host = host:gsub("^%s+", ""):gsub("%s+$", "")
  if host == "" then return end
  if host:sub(1, 1) == "-" or host:find("%s") then error("not a host name: " .. host, 0) end
  return open[target](ctx, host)
end

local variants = {
  { target = "tab", name = "ssh_connect", title = "Connect to SSH Host…", where = "a new tab" },
  { target = "split", name = "ssh_connect_split", title = "Connect to SSH Host in a Split…", where = "a pane on the right of the focused one" },
  { target = "session", name = "ssh_connect_session", title = "Connect to SSH Host in a New Session…", where = "a new session named after the host" },
}

for _, variant in ipairs(variants) do
  rex.action{
    name = variant.name,
    title = variant.title,
    description = "Pick a host from the ssh configuration and connect to it in " .. variant.where .. ". A name that matches no host is passed to ssh as typed, such as user@host.",
    category = "System",
    keywords = "ssh remote server host connect login " .. variant.target,
    args = { host = "string?" },
    run = function(ctx, args) return connect(ctx, args, variant.target) end,
  }
end
