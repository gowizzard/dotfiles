local common = require("common")
local check = common.check

local default_length = 64
local max_length = 4096

local function answered(value, why, detail)
  if value ~= nil then return value end
  if why == "cancelled" or why == "timeout" then return nil end
  error("no answer: " .. tostring(why) .. (detail and (" " .. detail) or ""), 0)
end

local function copy(text)
  local r = check(rex.exec({ "pbcopy" }, { stdin = text, env = { LC_CTYPE = "UTF-8" } }))
  if not r.ok then error("pbcopy failed: " .. r.stderr, 0) end
end

local function clipboard()
  local r = check(rex.exec({ "pbpaste" }, { env = { LC_CTYPE = "UTF-8" } }))
  if not r.ok then error("pbpaste failed: " .. r.stderr, 0) end
  return (r.stdout:gsub("[\r\n]+$", ""))
end

local function generate(length)
  local bytes = math.floor(length * 3 / 4) + 1
  local r = check(rex.exec({ "openssl", "rand", "-base64", tostring(bytes) }))
  if not r.ok then error("openssl failed: " .. r.stderr, 0) end
  local generated = r.stdout:gsub("%s", ""):sub(1, length)
  if #generated ~= length then error("openssl returned too few characters", 0) end
  return generated
end

local function hash(plaintext)
  local r = check(rex.exec({ "htpasswd", "-niB", "user" }, { stdin = plaintext }))
  if not r.ok then error("htpasswd failed: " .. r.stderr, 0) end
  local hashed = r.stdout:match("^user:(%S+)")
  if hashed == nil then error("htpasswd returned no hash", 0) end
  return hashed
end

rex.action{
  name = "generate_password",
  title = "Generate Password…",
  description = "Generate a random password of the given length and copy it to the clipboard.",
  category = "Passwords",
  keywords = "password random secret token openssl clipboard",
  args = { length = "integer?" },
  run = function(ctx, args)
    local length = args.length
    if length == nil then
      local text = answered(rex.ui.input{
        title = "Password length",
        value = tostring(default_length),
        confirm = "Generate password",
      })
      if text == nil then return end
      length = tonumber(text)
    end
    if length == nil or length % 1 ~= 0 or length < 1 or length > max_length then
      error("the length must be a whole number between 1 and " .. max_length, 0)
    end
    copy(generate(length))
    return { length = length, copied = true }
  end,
}

rex.action{
  name = "hash_password",
  title = "Hash Password…",
  description = "Hash a password with bcrypt and copy the hash to the clipboard. An empty answer hashes the password on the clipboard.",
  category = "Passwords",
  keywords = "password hash bcrypt htpasswd clipboard",
  args = { password = "string?" },
  run = function(ctx, args)
    local plaintext = args.password
    if plaintext == nil then
      plaintext = answered(rex.ui.input{
        title = "Hash password",
        placeholder = "Password, or leave empty to hash the clipboard",
        confirm = "Hash password",
      })
      if plaintext == nil then return end
    end
    if plaintext == "" then plaintext = clipboard() end
    if plaintext == "" then error("no password given and the clipboard is empty", 0) end
    local hashed = hash(plaintext)
    copy(hashed)
    return { hash = hashed, copied = true }
  end,
}
