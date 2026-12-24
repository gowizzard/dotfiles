local M = {}

M.terminal = "com.superlogical.terminal"
M.shell = "com.superlogical.terminal.shell"

function M.check(result, err)
  if err ~= nil then error(err, 0) end
  return result
end

function M.url_to_path(url)
  local path = url:match("^file://[^/]*(/.*)$") or url
  return (path:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

function M.cwd(ctx)
  if ctx.block_id == nil then return nil end
  local r = rex.block.call(M.terminal, "pwd", { block_id = ctx.block_id })
  if r == nil or r.pwd == nil or r.pwd == "" then return nil end
  return M.url_to_path(r.pwd)
end

function M.read_json(path)
  local f = io.open(path, "r")
  if f == nil then return {} end
  local data = rex.json.decode(f:read("*a")) or {}
  f:close()
  return data
end

function M.write_json(path, data)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "w")
  if f == nil then return end
  f:write(rex.json.encode(data))
  f:close()
  os.rename(tmp, path)
end

local shell_env

function M.shell_env()
  if shell_env ~= nil then return shell_env end
  local r = rex.exec({ os.getenv("SHELL") or "/bin/zsh", "-l", "-c", "env" }, { timeout = 10 })
  if r == nil or not r.ok then return {} end
  shell_env = {}
  for _, key in ipairs({ "PATH", "SSH_AUTH_SOCK" }) do
    shell_env[key] = ("\n" .. r.stdout):match("\n" .. key .. "=([^\n]*)")
  end
  return shell_env
end

function M.with_session(session_id, fn)
  local view = rex.call("session.view", { session_id = session_id })
  if view ~= nil then return fn(view) end
  local attached = rex.call("session.attach", { session_id = session_id })
  if attached == nil then return nil end
  local ok, result = pcall(fn, attached.view)
  rex.call("session.detach", { session_id = session_id })
  if not ok then error(result, 0) end
  return result
end

function M.project_tabs()
  local tabs = {}
  for _, session in ipairs(M.check(rex.call("session.list", {})).sessions or {}) do
    M.with_session(session.session_id, function(view)
      for _, window in ipairs(view.windows or {}) do
        if tabs[window.label] == nil then tabs[window.label] = { view = view, window = window } end
      end
    end)
  end
  return tabs
end

function M.activate_tab(tab)
  if tab.view.active_window_id == tab.window.window_id then return end
  for _, layer in ipairs(tab.window.layers or {}) do
    if layer.kind == "tiled" and layer.blocks ~= nil and layer.blocks[1] ~= nil then
      M.with_session(tab.view.session_id, function()
        M.check(rex.call("session.set_layer_state", {
          session_id = tab.view.session_id,
          layer_id = layer.layer_id,
          state = "normal",
          focus = true,
        }))
      end)
      return
    end
  end
end

local function locate_float(view, label)
  local current, here
  for _, window in ipairs(view.windows or {}) do
    local active = window.window_id == view.active_window_id
    if active then current = window end
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.kind ~= "tiled" and layer.blocks or {}) do
        if active and block.label == label then here = { layer = layer, block = block } end
      end
    end
  end
  return current, here
end

function M.toggle_float(label, opts)
  local bounds = { 0.1, 0.1, 0.8, 0.8 }
  local current, here = locate_float(M.check(rex.session.view{}), label)
  if current == nil then error("the session has no tab", 0) end

  if here ~= nil then
    local layer_id = here.layer.layer_id
    if here.layer.state ~= "minimized" and current.focused_block_id == here.block.block_id then
      M.check(rex.session.set_layer_state{ layer_id = layer_id, state = "minimized" })
      return { layer_id = layer_id, state = "minimized" }
    end
    M.check(rex.session.set_layer_state{ layer_id = layer_id, state = "normal", focus = true })
    return { layer_id = layer_id, state = "shown" }
  end

  local options = opts.options()
  local layer = M.check(rex.session.new_layer{
    window_id = current.window_id,
    bounds = bounds,
    focus = true,
    layout = rex.layout.block{ flavor = M.shell, label = label, options = options },
  })
  return { layer_id = layer.layer_id, state = "opened", directory = options.cwd }
end

return M
