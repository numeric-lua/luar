-- ffi/339_array_fill_void_ptr.lua -- void-pointer compatibility in array_fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local x = ffi.new("int[3]", {10, 20, 30})
local src = ffi.new("int *[2]")
src[0], src[1] = x, ffi.cast("int *", x) + 1

do
  local dst = ffi.new("void *[2]")
  ffi.array_fill(dst, src)
  H.eq(ffi.cast("int *", dst[0])[0], 10, "int*->void* first")
  H.eq(ffi.cast("int *", dst[1])[0], 20, "int*->void* second")
end

do
  local v = ffi.new("void *[2]")
  v[0], v[1] = x, ffi.cast("int *", x) + 2
  local dst = ffi.new("int *[2]")
  ffi.array_fill(dst, v)
  H.eq(dst[0][0], 10, "void*->int* first")
  H.eq(dst[1][0], 30, "void*->int* second")
end

do
  local c = ffi.new("char[4]", "abc")
  local cs = ffi.new("char *[1]")
  cs[0] = c
  local dst = ffi.new("void *[1]")
  ffi.array_fill(dst, cs)
  H.eq(ffi.string(ffi.cast("char *", dst[0])), "abc", "char*->void*")
end

do
  local f = ffi.new("float *[1]")
  local dst = ffi.new("int *[1]")
  H.raises(function () ffi.array_fill(dst, f) end,
           "incompatible source element type")
end

do
  local a = ffi.new("int *[2]")
  local b = ffi.new("int *[2]")
  H.eq(ffi.array_fill(a, b), a, "same pointer copy")
end

print("ffi/339_array_fill_void_ptr ok")
