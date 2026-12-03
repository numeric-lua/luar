-- ffi/424_array_fill_scalar_cdata_single_step.lua -- one-element scalar
-- cdata sources in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; } F424_Item;
]]

do
  local src = ffi.new("double", 1e300)
  local a = ffi.new("int64_t[2]", {7, 7})
  ffi.array_fill(a, src, 1, 1, 0, 2)
  H.eq(a[1], 0, "scalar cdata single overflow")
  H.eq(a[0], 7, "scalar cdata single start")
end

do
  local src = ffi.new("double", 0 / 0)
  local a = ffi.new("int64_t[2]", {7, 7})
  ffi.array_fill(a, src, 1, 0, 0, 2)
  H.eq(a[0], 0, "scalar cdata single NaN")
end

do
  local src = ffi.new("int", 3)
  local a = ffi.new("double[3]")
  ffi.array_fill(a, src, 1, 2, 0, 2)
  H.eq(a[2], 3.0, "scalar cdata int to double")
end

do
  local src = ffi.new("_Bool", true)
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, src, 1, 1, 0, 2)
  H.eq(a[1], 1, "scalar cdata bool")
end

do
  local src = ffi.new("F424_Item", {x = 5})
  local a = ffi.new("F424_Item[3]")
  ffi.array_fill(a, src, 1, 2, 0, 2)
  H.eq(a[2].x, 5, "scalar cdata aggregate fallback")
end

print("ffi/424_array_fill_scalar_cdata_single_step ok")
