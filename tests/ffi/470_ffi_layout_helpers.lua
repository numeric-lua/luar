-- ffi/470_ffi_layout_helpers.lua -- sizeof/alignof/offsetof for exported
-- and builtin types.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F470Pair { int a; int b; };
extern int helper_array[3];
]]

do
  H.eq(ffi.sizeof("struct F470Pair"), 8, "struct size")
  H.eq(ffi.alignof("struct F470Pair"), 4, "struct alignment")
  H.eq(ffi.offsetof("struct F470Pair", "b"), 4, "field offset")
end

do
  H.eq(ffi.sizeof("int[3]"), 3 * ffi.sizeof("int"), "array size")
  H.eq(ffi.alignof("double"), ffi.sizeof("double"), "double alignment")
end

do
  H.eq(ffi.sizeof("int *"), ffi.sizeof("void *"), "pointer size")
end

do
  local ok = pcall(ffi.sizeof, "struct F470Missing")
  H.eq(ok, false, "unknown type rejected")
end

do
  H.eq(ffi.offsetof("struct F470Pair", "a"), 0, "first field offset")
end

print("ffi/470_ffi_layout_helpers ok")
