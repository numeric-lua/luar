-- ffi/472_ffi_layout_attributes.lua -- packed/aligned attributes and offsets.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F472Packed { char c; int i; } __attribute__((packed));
struct F472Normal { char c; int i; };
struct F472Aligned { char c; int i; } __attribute__((aligned(16)));
union F472Union { int i; double d; };
]]

do
  H.eq(ffi.offsetof("struct F472Packed", "i"), 1, "packed field offset")
  H.eq(ffi.sizeof("struct F472Packed"), 5, "packed size")
end

do
  H.eq(ffi.offsetof("struct F472Normal", "i"), 4, "normal field offset")
  H.eq(ffi.sizeof("struct F472Normal"), 8, "normal size")
end

do
  H.eq(ffi.alignof("struct F472Aligned"), 16, "aligned alignment")
  H.eq(ffi.sizeof("struct F472Aligned"), 16, "aligned size")
end

do
  H.eq(ffi.offsetof("union F472Union", "i"), 0, "union first")
  H.eq(ffi.offsetof("union F472Union", "d"), 0, "union second")
end

do
  H.eq(ffi.sizeof("struct F472Packed[2]"), 10, "packed array stride")
end

print("ffi/472_ffi_layout_attributes ok")
