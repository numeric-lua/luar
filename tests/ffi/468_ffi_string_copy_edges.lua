-- tests/ffi/468_ffi_string_copy_edges.lua -- ffi.string/copy/fill defaults,
-- embedded NULs and zero-length edges.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/468_ffi_string_copy_edges: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")
local function hex (s)
  local t = {}
  for i = 1, #s do t[#t + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(t, " ")
end

local dst = ffi.new("uint8_t[8]",
                    { 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f, 0x7f })
ffi.copy(dst, "a\0b")
H.eq(hex(ffi.string(dst, 8)), "61 00 62 00 " .. "7f 7f 7f 7f",
     "implicit string copy includes the terminating NUL")
H.eq(#ffi.string(dst), 1, "ffi.string stops at the first embedded NUL")
H.eq(#ffi.string(dst, 0), 0, "zero length yields the empty string")
H.eq(ffi.string(dst + 4, 0), "", "zero length works on an interior pointer")

ffi.copy(dst, "xy")
H.eq(hex(ffi.string(dst, 8)), "78 79 00 00 " .. "7f 7f 7f 7f",
     "a shorter implicit copy leaves the tail intact")

ffi.fill(dst, 3)
H.eq(hex(ffi.string(dst, 8)), "00 00 00 00 " .. "7f 7f 7f 7f",
     "ffi.fill defaults to zero bytes")

ffi.fill(dst, 0, 0x41)
H.eq(hex(ffi.string(dst, 8)), "00 00 00 00 " .. "7f 7f 7f 7f",
     "a zero-length fill is a no-op")

ffi.copy(dst, "zz", 0)
H.eq(hex(ffi.string(dst, 8)), "00 00 00 00 " .. "7f 7f 7f 7f",
     "a zero-length copy is a no-op")
H.eq(hex(ffi.string(dst + 4, 2)), "7f 7f", "interior pointer with explicit count")

local zero = ffi.new("char[0]")
H.eq(ffi.sizeof(zero), 0, "a size-0 array is valid")
H.eq(ffi.string(zero, 0), "", "size-0 array with zero length")
ffi.fill(zero, 0, 0x41)
H.eq(ffi.sizeof(zero), 0, "size-0 fill keeps the array valid")

local src = ffi.new("uint8_t[4]", { 1, 0, 3, 4 })
local t2 = ffi.new("uint8_t[6]")
ffi.copy(t2, src, 4)
H.eq(hex(ffi.string(t2, 6)), "01 00 03 04 00 00",
     "cdata copy with an explicit length")
ffi.copy(t2, "q\0r", 3)
H.eq(hex(ffi.string(t2, 6)), "71 00 72 04 00 00",
     "explicit string copy keeps embedded NULs")

H.raises(function () return ffi.copy(t2, src) end, "length")
H.raises(function () return ffi.copy("x", "y", 1) end, "cdata")
H.raises(function () return ffi.fill("x", 1) end, "cdata")
print("ffi/468_ffi_string_copy_edges ok")
