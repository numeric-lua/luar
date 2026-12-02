-- ffi/423_array_fill_cdata_single_step.lua -- one-element cdata-array
-- sources in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F423_Item;
]]

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, src, 1, 1, 2, 2)
  H.eq(a[1], 3, "array cdata exact target")
  H.eq(a[3], 7, "array cdata exact tail")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("double[3]")
  ffi.array_fill(a, src, 1, 2, 2, 2)
  H.eq(a[2], 3.0, "array cdata conversion")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local p = ffi.cast("int *", src)
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, p, 1, 1, 3, 2)
  H.eq(a[1], 4, "pointer cdata source")
end

do
  local s = ffi.new("F423_Item", {x = 3, y = 4.5})
  local a = ffi.new("F423_Item[3]")
  ffi.array_fill(a, s, 1, 2, 0, 2)
  H.eq(a[2].x, 3, "aggregate cdata exact x")
  H.eq(a[2].y, 4.5, "aggregate cdata exact y")
end

do
  local src = ffi.new("int[2]", {1, 2})
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, src, 1, 1, 2, 2) end,
           "source range exceeds array")
  H.eq(a[1], 7, "cdata single step atomic")
  H.raises(function () ffi.array_fill(a, src, 1, 1, 0, 0) end,
           "step must be non%-zero")
end

print("ffi/423_array_fill_cdata_single_step ok")
