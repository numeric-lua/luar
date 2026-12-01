-- ffi/406_array_fill_scalar_bounds.lua -- bounded conversions for repeated
-- cdata scalar sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F406_Item;
]]

do
  local a = ffi.new("int64_t[3]", {7, 7, 7})
  ffi.array_fill(a, ffi.new("double", 1e300), 3)
  H.eq(a[0], 0, "scalar positive overflow")
  H.eq(a[1], 0, "scalar positive overflow 2")
  H.eq(a[2], 0, "scalar positive overflow 3")
end

do
  local a = ffi.new("int64_t[2]", {7, 7})
  ffi.array_fill(a, ffi.new("double", 0 / 0), 2)
  H.eq(a[0], 0, "scalar NaN first")
  H.eq(a[1], 0, "scalar NaN second")
end

do
  local a = ffi.new("uint64_t[2]", {7, 7})
  ffi.array_fill(a, ffi.new("double", -1.0), 2)
  H.eq(a[0], 0, "scalar negative unsigned")
  ffi.array_fill(a, ffi.new("double", 1e300), 2)
  H.eq(a[1], 0, "scalar unsigned overflow")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, ffi.new("double", 2.9), 2)
  H.eq(a[0], 2, "scalar truncation first")
  H.eq(a[1], 2, "scalar truncation second")
end

do
  local s = ffi.new("F406_Item", {x = 4, y = 5.5})
  local a = ffi.new("F406_Item[2]")
  ffi.array_fill(a, s, 2)
  H.eq(a[0].x, 4, "struct repeat first")
  H.eq(a[1].y, 5.5, "struct repeat second")
end

print("ffi/406_array_fill_scalar_bounds ok")
