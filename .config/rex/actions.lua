local common = require("common")
local terminal = common.terminal
local check = common.check

local function split_lines(text)
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line
  end
  return lines
end

local function last_output(text, with_command)
  local lines = split_lines(text)
  local current = #lines
  while current > 0 and lines[current] == "" do
    current = current - 1
  end
  if current == 0 then return nil, "the pane is empty" end

  local marker = lines[current]:match("^(%S+)")
  if marker == nil then return nil, "no prompt found in this pane" end
  local previous
  for i = current - 1, 1, -1 do
    if lines[i]:sub(1, #marker + 1) == marker .. " " then
      previous = i
      break
    end
  end
  if previous == nil then return nil, "no previous command in this pane" end

  local first, last = previous + (with_command and 0 or 1), current - 1
  while last >= first and lines[last] == "" do
    last = last - 1
  end
  if last < first then return nil, "the last command printed nothing" end
  return table.concat(lines, "\n", first, last)
end

local live_screen = { from = { tag = "active", x = 0, y = 0 } }

local function read(block_id, area)
  return check(rex.block.call(terminal, "format", {
    block_id = block_id,
    format = "text",
    trim = true,
    unwrap = true,
    area = area,
  })).content
end

rex.action{
  name = "copy_last_output",
  title = "Copy Last Command Output",
  description = "Copy the output of the previous command to the clipboard.",
  category = "Terminal",
  keywords = "clipboard pbcopy output",
  args = { command = "boolean?" },
  run = function(ctx, args)
    if ctx.block_id == nil then error("no focused pane", 0) end
    local output = last_output(read(ctx.block_id, live_screen), args.command)
    if output == nil then
      local err
      output, err = last_output(read(ctx.block_id), args.command)
      if output == nil then error(err, 0) end
    end
    local r = check(rex.exec({ "pbcopy" }, { stdin = output, env = { LC_CTYPE = "UTF-8" } }))
    if not r.ok then error("pbcopy failed: " .. r.stderr, 0) end
  end,
}
