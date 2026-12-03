-- diff-ffi/bitfields.lua -- bitfield layout and access.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct flags {
  unsigned int a : 3;
  unsigned int b : 5;
  unsigned int c : 8;
  unsigned int d : 16;
};
struct signed_bits {
  int low : 4;
  int high : 4;
};
]]
print(n(ffi.sizeof("struct flags")))
print(n(ffi.sizeof("struct signed_bits")))
local f = ffi.new("struct flags")
f.a = 7
f.b = 31
f.c = 255
f.d = 65535
print(n(f.a) .. "," .. n(f.b) .. "," .. n(f.c) .. "," .. n(f.d))
f.a = 8
print(n(f.a))
local s = ffi.new("struct signed_bits")
s.low = -3
s.high = 5
print(n(s.low) .. "," .. n(s.high))

-- Out-of-range assignments truncate to the field width.
local wrap = ffi.new("struct signed_bits")
wrap.low = 8
print(n(wrap.low))
wrap.low = -9
print(n(wrap.low))
f.a = 9
print(n(f.a))
