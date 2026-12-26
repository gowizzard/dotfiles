local common = require("common")
local check = common.check
local terminal = common.terminal

local ignored_programs = { claude = true }
local local_addresses = { ["127.0.0.1"] = true, ["::1"] = true, ["0.0.0.0"] = true, ["::"] = true }

local function url_for(entry)
  local host = "localhost"
  if not local_addresses[entry.address] then
    host = entry.address:find(":", 1, true) and ("[" .. entry.address:gsub("%%.*$", "") .. "]") or entry.address
  end
  return "http://" .. host .. ":" .. entry.port
end

local function process_label(process)
  if process == nil then return nil end
  local program = process.script or process.argv0 or process.name
  program = program:match("([^/]+)$") or program
  local dir = process.cwd and process.cwd:match("([^/]+)/*$")
  if dir == nil then return program end
  return program .. " in " .. dir
end

local function block_servers(block, window, rank)
  local r = rex.block.call(terminal, "ports", { block_id = block.block_id })
  if r == nil then return {} end
  local processes = {}
  for _, process in ipairs(r.processes or {}) do processes[process.pid] = process end
  local servers = {}
  for _, entry in ipairs(r.ports or {}) do
    local process = processes[entry.pid]
    if entry.protocol == "tcp" and not (process and ignored_programs[process.name]) then
      servers[#servers + 1] = {
        url = url_for(entry),
        port = entry.port,
        process = process_label(process),
        tab = window.label,
        rank = rank,
      }
    end
  end
  return servers
end

local function session_servers(ctx)
  local view = check(rex.session.view{})
  local servers, seen = {}, {}
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.creator_name == terminal then
          local rank = 3
          if block.block_id == ctx.block_id then
            rank = 1
          elseif window.window_id == view.active_window_id then
            rank = 2
          end
          for _, server in ipairs(block_servers(block, window, rank)) do
            if seen[server.url] == nil then
              seen[server.url] = true
              servers[#servers + 1] = server
            end
          end
        end
      end
    end
  end
  table.sort(servers, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.port < b.port
  end)
  return servers
end

local function only_choice(servers)
  if #servers == 1 then return servers[1] end
  if servers[1].rank == 1 and (servers[2] == nil or servers[2].rank ~= 1) then return servers[1] end
  return nil
end

local function answered(value, why, detail)
  if value ~= nil then return value end
  if why == "cancelled" or why == "timeout" then return nil end
  error("no answer: " .. tostring(why) .. (detail and (" " .. detail) or ""), 0)
end

rex.action{
  name = "open_dev_server",
  title = "Open Dev Server in Browser",
  description = "Open a port that a program in this session listens on in the browser. The focused pane's only port opens right away, otherwise pick one.",
  category = "Projects",
  keywords = "dev server localhost port browser http preview",
  run = function(ctx, args)
    if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and its ports are not on this Mac", 0) end
    local servers = session_servers(ctx)
    if #servers == 0 then
      rex.exec({ "sleep", "0.5" })
      servers = session_servers(ctx)
    end
    if #servers == 0 then error("no program in this session listens on a port", 0) end

    local server = only_choice(servers)
    if server == nil then
      local items = {}
      for _, candidate in ipairs(servers) do
        items[#items + 1] = {
          id = candidate.url,
          title = (candidate.url:gsub("^http://", "")),
          subtitle = candidate.process,
          detail = candidate.tab,
          icon = "globe",
        }
      end
      local url = answered(rex.ui.pick{
        title = "Open dev server",
        placeholder = "Filter ports",
        items = items,
      })
      if url == nil then return end
      server = { url = url }
    end

    check(rex.exec({ "open", server.url }))
    return { url = server.url }
  end,
}
