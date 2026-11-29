-- ffi/361_array_fill_zero_aggregate.lua -- zero aggregate cdata uses memset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F361_Item;
typedef union { int i; double d; } F361_Word;
]]

do
  local a = ffi.new("F361_Item[2]", {{x = 1, y = 2}, {x = 3, y = 4}})
  ffi.array_fill(a, ffi.new("F361_Item"))
  H.eq(a[0].x, 0, "struct zero first x")
  H.eq(a[1].y, 0.0, "struct zero last y")
end

do
  local a = ffi.new("F361_Word[2]")
  a[0].i, a[1].i = 7, 9
  ffi.array_fill(a, ffi.new("F361_Word"))
  H.eq(a[0].i, 0, "union zero first")
  H.eq(a[1].i, 0, "union zero last")
end

do
  local a = ffi.new("F361_Word[2]")
  a[0].d, a[1].d = 1.5, 2.5
  ffi.array_fill(a, ffi.new("F361_Word"))
  H.eq(a[0].d, 0.0, "union double zero first")
  H.eq(a[1].d, 0.0, "union double zero last")
end

do
  local a = ffi.new("F361_Item[4]", {{x = 9, y = 9}, {x = 9, y = 9}})
  a[3].x = 9
  ffi.array_fill(a, ffi.new("F361_Item"), 2, 1)
  H.eq(a[0].x, 9, "aggregate zero offset start")
  H.eq(a[1].x, 0, "aggregate zero offset first")
  H.eq(a[2].y, 0.0, "aggregate zero offset second")
  H.eq(a[3].x, 9, "aggregate zero offset tail")
end

do
  local a = ffi.new("F361_Item[2]")
  ffi.array_fill(a, ffi.new("F361_Item", {x = 5, y = 6.5}))
  H.eq(a[0].x, 5, "aggregate nonzero first")
  H.eq(a[1].y, 6.5, "aggregate nonzero last")
end

print("ffi/361_array_fill_zero_aggregate ok")
