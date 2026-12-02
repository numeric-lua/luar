-- ffi/418_array_fill_step_single.lua -- one-element strided fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F418_Item;
]]

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, {9}, 1, 1, 0, 2)
  H.eq(a[0], 7, "single scalar start")
  H.eq(a[1], 9, "single scalar target")
  H.eq(a[2], 7, "single scalar tail")
end

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "z", 1, 2, 0, 2)
  H.eq(a[2], string.byte("z"), "single string target")
end

do
  local s = ffi.new("F418_Item", {x = 3, y = 4.5})
  local a = ffi.new("F418_Item[3]")
  ffi.array_fill(a, {s}, 1, 1, 0, 2)
  H.eq(a[1].x, 3, "single struct x")
  H.eq(a[1].y, 4.5, "single struct y")
end

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, nil, 1, 3, 0, -2)
  H.eq(a[3], 0, "single nil target")
  H.eq(a[1], 7, "single nil tail")
end

do
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, true, 1, 2, 0, 2)
  H.eq(a[2], 1, "single bool target")
  H.eq(a[0], 7, "single bool tail")
end

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, {"bad"}, 1, 1, 0, 2) end,
           "cannot convert")
  H.eq(a[1], 7, "single stride atomic")
end

print("ffi/418_array_fill_step_single ok")
