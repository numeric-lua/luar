-- ffi/373_array_fill_single.lua -- single scalar fills write directly.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F373_Item;
]]

do
  local a = ffi.new("int[2]", {9, 9})
  ffi.array_fill(a, 7, 1, 1)
  H.eq(a[0], 9, "single int start")
  H.eq(a[1], 7, "single int value")
end

do
  local a = ffi.new("double[1]")
  ffi.array_fill(a, 1.5)
  H.eq(a[0], 1.5, "single double")
end

do
  local a = ffi.new("_Bool[1]", {true})
  ffi.array_fill(a, false)
  H.eq(a[0], false, "single false")
  ffi.array_fill(a, true)
  H.eq(a[0], true, "single true")
end

do
  local a = ffi.new("F373_Item[1]", {{x = 3, y = 4.5}})
  ffi.array_fill(a, ffi.new("F373_Item", {x = 8, y = 9.5}))
  H.eq(a[0].x, 8, "single struct x")
  H.eq(a[0].y, 9.5, "single struct y")
end

do
  local a = ffi.new("int[1]", {5})
  H.raises(function () ffi.array_fill(a, {"bad"}, 1) end,
           "cannot convert string")
  H.eq(a[0], 5, "single error atomic")
  H.raises(function () ffi.array_fill(a, 7, 2) end, "count exceeds array")
end

print("ffi/373_array_fill_single ok")
