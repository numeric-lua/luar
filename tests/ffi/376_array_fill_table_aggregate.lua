-- ffi/376_array_fill_table_aggregate.lua -- one-element aggregate cdata
-- table values copy directly when the CType matches.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F376_Item;
typedef struct { int z; } F376_Other;
typedef union { int i; double d; } F376_Word;
]]

do
  local a = ffi.new("F376_Item[1]")
  local s = ffi.new("F376_Item", {x = 3, y = 4.5})
  ffi.array_fill(a, {s}, 1)
  H.eq(a[0].x, 3, "struct cdata x")
  H.eq(a[0].y, 4.5, "struct cdata y")
end

do
  local a = ffi.new("F376_Word[1]")
  local u = ffi.new("F376_Word")
  u.i = 9
  ffi.array_fill(a, {u}, 1)
  H.eq(a[0].i, 9, "union cdata")
end

do
  local a = ffi.new("int[2][2]")
  local src = ffi.new("int[2]", {4, 5})
  ffi.array_fill(a, {src}, 1)
  H.eq(a[0][0], 4, "array cdata first")
  H.eq(a[0][1], 5, "array cdata second")
end

do
  local a = ffi.new("F376_Item[1]", {{x = 7, y = 8}})
  local bad = ffi.new("F376_Other", {z = 1})
  H.raises(function () ffi.array_fill(a, {bad}, 1) end,
           "cannot convert")
  H.eq(a[0].x, 7, "mismatched cdata atomic x")
  H.eq(a[0].y, 8, "mismatched cdata atomic y")
end

do
  local a = ffi.new("F376_Item[2]")
  local s = ffi.new("F376_Item", {x = 6, y = 7.5})
  ffi.array_fill(a, {s}, 1, 1)
  H.eq(a[0].x, 0, "aggregate offset start")
  H.eq(a[1].x, 6, "aggregate offset value")
  H.eq(a[1].y, 7.5, "aggregate offset y")
end

print("ffi/376_array_fill_table_aggregate ok")
