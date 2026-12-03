-- diff/utf8.lua -- UTF-8 library.
local out = {}
local function add (fmt, ...) out[#out + 1] = string.format(fmt, ...) end

local s = "aé中"
add("len %d %d", utf8.len(s), #s)
add("char %s", utf8.char(0x61, 0xE9, 0x4E2D))
local codes = {}
for _, c in utf8.codes(s) do codes[#codes + 1] = c end
add("codes %s", table.concat(codes, ","))
local points = {}
for p, c in utf8.codes("héllo") do points[#points + 1] = p .. ":" .. c end
add("positions %s", table.concat(points, " "))
add("offset %s", tostring(utf8.offset(s, 2)))
add("offset-end %s", tostring(utf8.offset(s, -1)))
add("codepoint %s", tostring(utf8.codepoint(s, 1, -1)))
local ok, pos = utf8.len("\xFF")
add("invalid %s %s", tostring(ok), tostring(pos))
add("charpattern %d", #utf8.charpattern)
add("escape %s", utf8.escape("\\x41\\u{42}"))

print(table.concat(out, "\n"))
