-- ffi/378_array_fill_scalar_aggregate.lua -- one-element aggregate cdata
-- sources copy directly.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F378_Item;
typedef union { int i; double d; } F378_Word;
]]

do
  local a = ffi.new("F378_Item[2]")
  local s = ffi.new("F378_Item", {x = 5, y = 6.5})
  ffi.array_fill(a, s, 1, 1)
  H.eq(a[1].x, 5, "struct scalar x")
  H.eq(a[1].y, 6.5, "struct scalar y")
  H.eq(a[0].x, 0, "struct scalar start")
end

do
  local a = ffi.new("F378_Word[1]")
  local u = ffi.new("F378_Word")
  u.i = 9
  ffi.array_fill(a, u, 1)
  H.eq(a[0].i, 9, "union scalar")
end

do
  local a = ffi.new("int *[2]")
  a[0], a[1] = ffi.cast("int *", 1), ffi.cast("int *", 2)
  ffi.array_fill(a, 0, 1, 1)
  H.eq(a[0], ffi.cast("int *", 1), "pointer zero start")
  H.eq(a[1], nil, "pointer zero target")
end

do
  local a = ffi.new("F378_Item[3]", {{x = 9}, {x = 9}, {x = 9}})
  local s = ffi.new("F378_Item", {x = 3, y = 4.5})
  ffi.array_fill(a, s, 1, 2)
  H.eq(a[1].x, 9, "aggregate offset start")
  H.eq(a[2].x, 3, "aggregate offset value")
  H.eq(a[2].y, 4.5, "aggregate offset y")
end

do
  local a = ffi.new("F378_Item[1]")
  local s = ffi.new("F378_Item", {x = -2, y = 1.25})
  ffi.array_fill(a, s)
  H.eq(a[0].x, -2, "aggregate nonzero x")
  H.eq(a[0].y, 1.25, "aggregate nonzero y")
end

print("ffi/378_array_fill_scalar_aggregate ok")
