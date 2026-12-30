local common = require("common")
local dotfiles = require("dotfiles")
local terminal = common.terminal
local shell = common.shell
local check = common.check

local label = "updates"
local command = { "fish", "-c", "update_all" }
local bounds = { 0.1, 0.1, 0.8, 0.8 }

local function find_layer(view)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      if layer.kind == "floating" then
        for _, block in ipairs(layer.blocks or {}) do
          if block.label == label then return layer, block, window end
        end
      end
    end
  end
  return nil
end

local function has_exited(session_id, block_id)
  local process = rex.block.call(terminal, "process", { session_id = session_id, block_id = block_id })
  return process ~= nil and process.child == nil and process.last_exit ~= nil
end

rex.action{
  name = "update_all",
  title = "Update Everything",
  description = "Switch to the dotfiles session and run the update_all fish function there in a floating pane. From the dotfiles session, show and hide that pane while it runs, and start over once it has finished.",
  category = "System",
  keywords = "brew homebrew dotfiles pipx npm upgrade update",
  run = function(ctx, args)
    if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and the dotfiles are here", 0) end
    local target = dotfiles.open()
    local session_id = target.session_id
    local here = ctx.session_id == session_id

    local result = common.with_session(session_id, function(view)
      local layer, block, window = find_layer(view)
      if layer ~= nil and has_exited(session_id, block.block_id) then
        check(rex.call("session.close_layer", { session_id = session_id, layer_id = layer.layer_id }))
        layer = nil
      end
      if layer ~= nil then
        local shown = here
          and layer.state ~= "minimized"
          and window.window_id == view.active_window_id
          and window.focused_block_id == block.block_id
        check(rex.call("session.set_layer_state", {
          session_id = session_id,
          layer_id = layer.layer_id,
          state = shown and "minimized" or "normal",
          focus = not shown,
        }))
        return { layer_id = layer.layer_id, shown = not shown }
      end

      local created = check(rex.call("session.new_layer", {
        session_id = session_id,
        window_id = target.window_id,
        bounds = bounds,
        focus = true,
        layout = rex.layout.block{
          flavor = shell,
          label = label,
          options = { command = command, exit = { on_completion = false } },
        },
      }))
      return { layer_id = created.layer_id, running = true }
    end)

    if not here then rex.client.queue("session.select", { session_id = session_id }) end
    return result
  end,
}
