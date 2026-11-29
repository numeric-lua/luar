-- ffi/348_array_fill_atomic.lua -- table fills commit only after every
-- element converts successfully.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F348_Item;
]]

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  H.raises(function () ffi.array_fill(a, {1, 2, "bad", 4}) end,
           "cannot convert string")
  H.eq(a[0], 9, "scalar error first unchanged")
  H.eq(a[1], 9, "scalar error second unchanged")
  H.eq(a[2], 9, "scalar error third unchanged")
  H.eq(a[3], 9, "scalar error tail unchanged")
end

do
  local a = ffi.new("F348_Item[2]", {{x = 7, y = 8}, {x = 9, y = 10}})
  H.raises(function ()
    ffi.array_fill(a, {{x = 1, y = 2}, {x = "bad", y = 4}})
  end, "cannot convert string")
  H.eq(a[0].x, 7, "struct error first x")
  H.eq(a[0].y, 8, "struct error first y")
  H.eq(a[1].x, 9, "struct error second x")
  H.eq(a[1].y, 10, "struct error second y")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, {1, 2, 3}, 2, 1)
  H.eq(a[0], 9, "success offset start")
  H.eq(a[1], 1, "success offset first")
  H.eq(a[2], 2, "success offset second")
  H.eq(a[3], 9, "success offset tail")
end

do
  local a = ffi.new("F348_Item[1]")
  ffi.array_fill(a, {{x = 3, y = 4}})
  H.eq(a[0].x, 3, "struct success x")
  H.eq(a[0].y, 4, "struct success y")
end

print("ffi/348_array_fill_atomic ok")
