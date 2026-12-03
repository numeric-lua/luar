-- ffi/428_array_fill_pointer_single_reverse.lua -- one-element pointer
-- sources with negative destination steps.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
typedef int (*F428_Fn)(int);
]]

do
  local src = ffi.new("int *[2]")
  src[1] = ffi.cast("int *", 7)
  local a = ffi.new("int *[4]")
  ffi.array_fill(a, src, 1, 3, 1, -2)
  H.eq(a[3], src[1], "int pointer reverse target")
  H.eq(a[1], nil, "int pointer reverse tail")
end

do
  local src = ffi.new("void *[2]")
  src[0] = ffi.cast("void *", 5)
  local a = ffi.new("void *[3]")
  ffi.array_fill(a, src, 1, 2, 0, -2)
  H.eq(a[2], src[0], "void pointer reverse target")
end

do
  local f = ffi.cast("F428_Fn", ffi.C.abs)
  local src = ffi.new("F428_Fn[2]")
  src[1] = f
  local a = ffi.new("F428_Fn[4]")
  ffi.array_fill(a, src, 1, 2, 1, -2)
  H.eq(a[2](-6), 6, "function pointer reverse")
end

do
  local src = ffi.new("int *[1]")
  local a = ffi.new("int *[2]")
  H.raises(function () ffi.array_fill(a, src, 1, 1, 1, -2) end,
           "source range exceeds array")
end

do
  local src = ffi.new("int *[2]")
  local a = ffi.new("int *[1]")
  H.raises(function () ffi.array_fill(a, src, 2, 0, 0, -2) end,
           "range exceeds array")
end

print("ffi/428_array_fill_pointer_single_reverse ok")
