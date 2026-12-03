-- diff-ffi/strings.lua -- ffi.string/copy/fill on cdata buffers.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function hex (s)
  local parts = {}
  for i = 1, #s do parts[#parts + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(parts, " ")
end

local buf = ffi.new("char[8]")
ffi.copy(buf, "abc\0", 5)
print(hex(ffi.string(buf)))
print(n(#ffi.string(buf)))
ffi.fill(buf, 8, 0x41)
print(hex(ffi.string(buf, 8)))

local raw = ffi.new("uint8_t[4]", { 1, 2, 255, 0 })
ffi.copy(buf, raw, 4)
print(hex(ffi.string(buf, 4)))

local wide = ffi.new("char[16]")
ffi.copy(wide, "hello", 6)
print(hex(ffi.string(wide, 6)))
print(n(ffi.sizeof(wide)))
