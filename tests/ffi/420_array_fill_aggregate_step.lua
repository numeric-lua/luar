-- ffi/420_array_fill_aggregate_step.lua -- repeated aggregate/scalar cdata
-- sources with destination steps.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F420_Item;
typedef union { int i; double d; } F420_Word;
]]

do
  local s = ffi.new("F420_Item", {x = 3, y = 4.5})
  local a = ffi.new("F420_Item[5]")
  ffi.array_fill(a, s, 2, 0, 0, 2)
  H.eq(a[0].x, 3, "struct step first")
  H.eq(a[2].x, 3, "struct step second")
  H.eq(a[2].y, 4.5, "struct step y")
end

do
  local u = ffi.new("F420_Word")
  u.i = 9
  local a = ffi.new("F420_Word[4]")
  ffi.array_fill(a, u, 2, 1, 0, 2)
  H.eq(a[1].i, 9, "union step first")
  H.eq(a[3].i, 9, "union step second")
end

do
  local b = ffi.new("_Bool", true)
  local a = ffi.new("int[5]")
  ffi.array_fill(a, b, 3, 0, 0, 2)
  H.eq(a[0], 1, "bool step first")
  H.eq(a[2], 1, "bool step second")
  H.eq(a[4], 1, "bool step third")
end

do
  local s = ffi.new("F420_Item", {x = 1, y = 2})
  local a = ffi.new("F420_Item[4]")
  ffi.array_fill(a, s, 2, 3, 0, -2)
  H.eq(a[3].x, 1, "struct reverse first")
  H.eq(a[1].x, 1, "struct reverse second")
end

do
  local s = ffi.new("F420_Item", {x = 1, y = 2})
  local a = ffi.new("F420_Item[2]")
  H.raises(function () ffi.array_fill(a, s, 2, 0, 0, 3) end,
           "range exceeds array")
  H.eq(a[0].x, 0, "aggregate step atomic")
end

print("ffi/420_array_fill_aggregate_step ok")
