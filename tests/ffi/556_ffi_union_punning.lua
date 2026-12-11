-- ffi/556_ffi_union_punning.lua -- union bit reinterpretation.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
union F556F { unsigned int u; float f; };
union F556D { unsigned long long u; double d; };
union F556B { unsigned int u; unsigned char b[4]; };
]]

do
  local x = ffi.new("union F556F")
  x.u = 0x3f800000
  H.eq(x.f, 1.0, "int bits to float")
end

do
  local x = ffi.new("union F556F")
  x.f = 2.0
  H.eq(string.format("%08x", x.u), "40000000", "float bits to int")
end

do
  local y = ffi.new("union F556D")
  y.d = 1.0
  H.eq(string.format("%016x", y.u), "3ff0000000000000", "double bits")
end

do
  local b = ffi.new("union F556B")
  b.u = 0x04030201
  H.eq(b.b[0], 1, "little endian byte 0")
  H.eq(b.b[3], 4, "little endian byte 3")
end

do
  local y = ffi.new("union F556D")
  y.d = -0.0
  H.eq(string.format("%016x", y.u), "8000000000000000", "negative zero bits")
end

print("ffi/556_ffi_union_punning ok")
