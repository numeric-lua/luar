-- ffi/474_ffi_bitfield_layout.lua -- bitfield offset/bit/width tuples.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F474Bits { unsigned a : 3; unsigned b : 5; unsigned c : 8; };
struct F474Packed { unsigned a : 3; unsigned b : 5; } __attribute__((packed));
union F474Union { unsigned a : 3; unsigned b : 5; };
]]

do
  local off, bit, width = ffi.offsetof("struct F474Bits", "a")
  H.eq(off, 0, "a offset")
  H.eq(bit, 0, "a bit")
  H.eq(width, 3, "a width")
end

do
  local off, bit, width = ffi.offsetof("struct F474Bits", "b")
  H.eq(off, 0, "b offset")
  H.eq(bit, 3, "b bit")
  H.eq(width, 5, "b width")
end

do
  local off, bit, width = ffi.offsetof("struct F474Bits", "c")
  H.eq(off, 0, "c offset")
  H.eq(bit, 8, "c bit")
  H.eq(width, 8, "c width")
end

do
  local off, bit, width = ffi.offsetof("struct F474Packed", "b")
  H.eq(off, 0, "packed b offset")
  H.eq(bit, 3, "packed b bit")
  H.eq(width, 5, "packed b width")
end

do
  local off, bit, width = ffi.offsetof("union F474Union", "b")
  H.eq(off, 0, "union b offset")
  H.eq(bit, 0, "union b bit")
  H.eq(width, 5, "union b width")
end

print("ffi/474_ffi_bitfield_layout ok")
