-- diff-ffi/string_copy_edges.lua -- copy/fill defaults and zero-length edges.
local ffi = require("ffi")
local function hex (s)
  local t = {}
  for i = 1, #s do t[#t + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(t, " ")
end
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

local dst = ffi.new("uint8_t[8]",
                    { 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f })
ffi.copy(dst, "a\0b")
print(hex(ffi.string(dst, 8)))
print(n(#ffi.string(dst)))
ffi.copy(dst, "xy")
print(hex(ffi.string(dst, 8)))
ffi.fill(dst, 3)
print(hex(ffi.string(dst, 8)))
ffi.fill(dst, 0, 0x41)
print(hex(ffi.string(dst, 8)))
ffi.copy(dst, "zz", 0)
print(hex(ffi.string(dst, 8)))
print(n(#ffi.string(dst, 0)))
print(hex(ffi.string(dst + 4, 0)))
print(hex(ffi.string(dst + 4, 2)))
local zero = ffi.new("char[0]")
print(n(ffi.sizeof(zero)), n(#ffi.string(zero, 0)))
ffi.fill(zero, 0, 0x41)
print(n(ffi.sizeof(zero)))
local src = ffi.new("uint8_t[4]", { 1, 0, 3, 4 })
local t2 = ffi.new("uint8_t[6]")
ffi.copy(t2, src, 4)
print(hex(ffi.string(t2, 6)))
ffi.copy(t2, "q\0r", 3)
print(hex(ffi.string(t2, 6)))
print((pcall(function () return ffi.copy(t2, src) end)))
print((pcall(function () return ffi.copy("x", "y", 1) end)))
print((pcall(function () return ffi.fill("x", 1) end)))
