-- ffi/413_array_fill_pointer_step.lua -- strided pointer sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
typedef int (*F413_Fn)(int);
]]

do
  local src = ffi.new("int[4]", {10, 20, 30, 40})
  local p = ffi.cast("int *", src)
  local dst = ffi.new("int[4]")
  ffi.array_fill(dst, p, 2, 0, 0, 1, 2)
  H.eq(dst[0], 10, "pointer source first")
  H.eq(dst[1], 30, "pointer source second")
end

do
  local src = ffi.new("void *[3]")
  src[0] = ffi.cast("void *", 1)
  src[2] = ffi.cast("void *", 3)
  local p = ffi.cast("void **", src)
  local dst = ffi.new("void *[2]")
  ffi.array_fill(dst, p, 2, 0, 0, 1, 2)
  H.eq(dst[0], src[0], "void pointer first")
  H.eq(dst[1], src[2], "void pointer second")
end

do
  local f = ffi.cast("F413_Fn", ffi.C.abs)
  local src = ffi.new("F413_Fn[2]")
  src[0], src[1] = f, f
  local p = ffi.cast("F413_Fn *", src)
  local dst = ffi.new("F413_Fn[1]")
  ffi.array_fill(dst, p, 1, 0, 1, 1, 1)
  H.eq(dst[0](-5), 5, "function pointer source")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local p = ffi.cast("int *", src)
  local dst = ffi.new("int[2]")
  H.raises(function () ffi.array_fill(dst, p, 3, 0, 0, 2, 2) end,
           "range exceeds array")
  H.eq(dst[0], 0, "pointer stride atomic")
end

do
  local src = ffi.new("int[2]", {1, 2})
  local p = ffi.cast("int *", src)
  local dst = ffi.new("int[3]")
  ffi.array_fill(dst, p, 2, 1, 0, 1, 1)
  H.eq(dst[1], 1, "pointer destination offset first")
  H.eq(dst[2], 2, "pointer destination offset second")
  H.eq(dst[0], 0, "pointer destination offset start")
end

print("ffi/413_array_fill_pointer_step ok")
