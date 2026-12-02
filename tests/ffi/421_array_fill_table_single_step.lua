-- ffi/421_array_fill_table_single_step.lua -- one-element plain-table fast
-- path with a destination step.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F421_Item;
]]

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, {9}, 1, 1, 0, 2)
  H.eq(a[1], 9, "table scalar target")
  H.eq(a[0], 7, "table scalar start")
end

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, {ffi.new("int", 4)}, 1, 3, 0, -2)
  H.eq(a[3], 4, "table cdata scalar target")
  H.eq(a[1], 7, "table cdata scalar tail")
end

do
  local s = ffi.new("F421_Item", {x = 3, y = 4.5})
  local a = ffi.new("F421_Item[3]")
  ffi.array_fill(a, {s}, 1, 2, 0, 2)
  H.eq(a[2].x, 3, "table cdata aggregate x")
  H.eq(a[2].y, 4.5, "table cdata aggregate y")
end

do
  local a = ffi.new("F421_Item[3]")
  ffi.array_fill(a, {{x = 6, y = 7.5}}, 1, 1, 0, 2)
  H.eq(a[1].x, 6, "table aggregate field x")
  H.eq(a[1].y, 7.5, "table aggregate field y")
end

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, {}, 1, 1, 0, 2) end,
           "source range exceeds table")
  H.raises(function () ffi.array_fill(a, {1, "bad"}, 1, 1, 1, 2) end,
           "cannot convert")
  H.eq(a[1], 7, "table single step atomic")
end

print("ffi/421_array_fill_table_single_step ok")
