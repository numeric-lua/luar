-- ffi/427_array_fill_pointer_single_step.lua -- one-element pointer cdata
-- sources in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
typedef int (*F427_Fn)(int);
]]

do
  local src = ffi.new("int *[2]")
  src[0] = ffi.cast("int *", 1)
  local a = ffi.new("int *[3]")
  ffi.array_fill(a, src, 1, 1, 0, 2)
  H.eq(a[1], src[0], "int pointer single")
end

do
  local src = ffi.new("void *[2]")
  src[0] = ffi.cast("void *", 2)
  local a = ffi.new("void *[3]")
  ffi.array_fill(a, src, 1, 2, 0, 2)
  H.eq(a[2], src[0], "void pointer single")
end

do
  local f = ffi.cast("F427_Fn", ffi.C.abs)
  local src = ffi.new("F427_Fn[2]")
  src[0] = f
  local a = ffi.new("F427_Fn[3]")
  ffi.array_fill(a, src, 1, 0, 0, 2)
  H.eq(a[0](-4), 4, "function pointer single")
end

do
  local src = ffi.new("int *[2]")
  src[1] = ffi.cast("int *", 3)
  local a = ffi.new("int *[3]")
  ffi.array_fill(a, src, 1, 2, 1, 2)
  H.eq(a[2], src[1], "pointer source offset")
end

do
  local src = ffi.new("int *[1]")
  local a = ffi.new("int *[2]")
  H.raises(function () ffi.array_fill(a, src, 1, 0, 1, 2) end,
           "source range exceeds array")
end

print("ffi/427_array_fill_pointer_single_step ok")
