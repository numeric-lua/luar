-- ffi/326_array_fill_aggregate.lua -- table/cdata sources whose elements are
-- aggregates, using the normal assignment conversions.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F326_Point;
typedef struct { int id; int v[2]; } F326_Rec;
]]

do
  local a = ffi.new("F326_Point[3]")
  ffi.array_fill(a, {{x = 1, y = 1.5}, {x = 2, y = 2.5}})
  H.eq(a[0].x, 1, "point 1 x")
  H.eq(a[0].y, 1.5, "point 1 y")
  H.eq(a[1].x, 2, "point 2 x")
  H.eq(a[2].x, 0, "point tail")
end

do
  local a = ffi.new("F326_Rec[2]")
  ffi.array_fill(a, {{id = 7, v = {8, 9}}})
  H.eq(a[0].id, 7, "record id")
  H.eq(a[0].v[0], 8, "record v0")
  H.eq(a[0].v[1], 9, "record v1")
  H.eq(a[1].id, 0, "record tail")
end

do
  local a = ffi.new("char[2][4]")
  ffi.array_fill(a, {"ab", "cde"})
  H.eq(ffi.string(a[0]), "ab", "char array 1")
  H.eq(ffi.string(a[1]), "cde", "char array 2")
end

do
  local src = ffi.new("F326_Point[2]", {{x = 3, y = 3.5}, {x = 4, y = 4.5}})
  local a = ffi.new("F326_Point[3]")
  ffi.array_fill(a, src, 2, 1)
  H.eq(a[0].x, 0, "cdata aggregate start")
  H.eq(a[1].x, 3, "cdata aggregate first")
  H.eq(a[2].y, 4.5, "cdata aggregate second")
  local p = ffi.cast("F326_Point *", a)
  ffi.array_fill(p, src, 1, 0, 1)
  H.eq(a[0].x, 4, "cdata pointer aggregate")
end

do
  local a = ffi.new("F326_Point[2]")
  ffi.array_fill(a, {{x = 1, y = 1.5}}, nil, 1)
  H.eq(a[0].x, 0, "aggregate offset start")
  H.eq(a[1].y, 1.5, "aggregate offset tail")
  H.raises(function ()
    ffi.array_fill(a, {{x = 1, y = 1.5}, {x = 2, y = 2.5}}, 2, 1)
  end, "range exceeds array")
end

print("ffi/326_array_fill_aggregate ok")
