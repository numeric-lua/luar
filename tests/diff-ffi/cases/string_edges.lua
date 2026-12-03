-- diff-ffi/string_edges.lua -- ffi.string offsets, lengths and embedded NULs.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function hex (s)
  local parts = {}
  for i = 1, #s do parts[#parts + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(parts, " ")
end

local buf = ffi.new("char[8]", "a\0b\0c")
print(hex(ffi.string(buf)))
print(hex(ffi.string(buf, 5)))
print(hex(ffi.string(buf + 2)))
print(n(#ffi.string(buf, 0)))
print(hex(ffi.string(buf + 1, 3)))

local source = ffi.new("uint8_t[6]", { 1, 2, 0, 3, 4, 5 })
local target = ffi.new("uint8_t[6]")
ffi.copy(target, source, 6)
print(hex(ffi.string(target, 6)))
ffi.fill(target, 6, 0)
print(hex(ffi.string(target, 6)))
print(n(ffi.sizeof(buf)))
