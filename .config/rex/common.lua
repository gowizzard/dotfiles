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

return M
