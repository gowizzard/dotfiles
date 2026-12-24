local common = require("common")
local check = common.check

local function dotfiles_root()
  local config = os.getenv("HOME") .. "/.config/rex"
  local r = check(rex.exec({ "git", "-C", config, "rev-parse", "--show-toplevel" }))
  if not r.ok then error("cannot find the dotfiles repository from " .. config, 0) end
  return (r.stdout:gsub("%s+$", ""))
end

local M = {}

function M.open()
  local dir = dotfiles_root()
  local name = dir:match("([^/]+)$")
  local tab = common.project_tabs()[name]
  if tab ~= nil then
    common.activate_tab(tab)
    return { session_id = tab.view.session_id, window_id = tab.window.window_id, state = "selected" }
  end
  local session_id = check(rex.call("session.create", {
    label = name,
    initial_windows = {
      { layout = rex.layout.block{ flavor = common.shell, options = { cwd = dir } } },
    },
  })).session_id
  local window_id = common.with_session(session_id, function(view) return view.active_window_id end)
  return { session_id = session_id, window_id = window_id, state = "created" }
end

rex.action{
  name = "go_to_dotfiles",
  title = "Go to Dotfiles",
  description = "Switch to the session that has a tab for the dotfiles repository, creating the session when there is none.",
  category = "Dotfiles",
  keywords = "dotfiles config settings session switch",
  run = function(ctx, args)
    if ctx.server ~= nil then error("the session is on " .. ctx.server .. ", and the dotfiles are here", 0) end
    local target = M.open()
    rex.client.queue("session.select", { session_id = target.session_id })
    return { session_id = target.session_id, state = target.state }
  end,
}

return M
