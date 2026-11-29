-- ffi/359_array_fill_zero_scalar.lua -- repeated zero uses memset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int32_t[1000]", {1})
  ffi.array_fill(a, 0)
  H.eq(a[0], 0, "int zero first")
  H.eq(a[999], 0, "int zero last")
end

do
  local a = ffi.new("double[3]", {1.5, 2.5, 3.5})
  ffi.array_fill(a, 0.0)
  H.eq(a[0], 0.0, "float zero first")
  H.eq(a[2], 0.0, "float zero last")
end

do
  local a = ffi.new("_Bool[3]", {true, true, true})
  ffi.array_fill(a, false)
  H.eq(a[0], false, "bool zero first")
  H.eq(a[2], false, "bool zero last")
end

do
  local a = ffi.new("int[5]", {9, 9, 9, 9, 9})
  ffi.array_fill(a, 0, 2, 1)
  H.eq(a[0], 9, "zero offset start")
  H.eq(a[1], 0, "zero offset first")
  H.eq(a[2], 0, "zero offset second")
  H.eq(a[3], 9, "zero offset tail")
end

do
  local a = ffi.new("int[2]", {1, 2})
  ffi.array_fill(a, 7)
  H.eq(a[0], 7, "nonzero first")
  H.eq(a[1], 7, "nonzero last")
end

print("ffi/359_array_fill_zero_scalar ok")
