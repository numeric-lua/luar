-- ffi/332_aggregate_totable.lua -- aggregate references from array_totable.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F332_Item;
typedef union { int i; double d; } F332_Word;
]]

do
  local a = ffi.new("F332_Item[3]", {{x = 1, y = 1.5}, {x = 2, y = 2.5}})
  local t = ffi.array_totable(a)
  H.eq(#t, 3, "struct table length")
  H.eq(t[1].x, 1, "struct first x")
  H.eq(t[2].y, 2.5, "struct second y")
  H.eq(t[3].x, 0, "struct tail")
end

do
  local u = ffi.new("F332_Word[2]")
  u[0].i, u[1].i = 7, 9
  local t = ffi.array_totable(u)
  H.eq(t[1].i, 7, "union first")
  H.eq(t[2].i, 9, "union second")
end

do
  local t
  do
    local a = ffi.new("F332_Item[1]", {{x = 42, y = 4.5}})
    t = ffi.array_totable(a)
  end
  collectgarbage()
  collectgarbage()
  H.eq(t[1].x, 42, "table reference keeps source alive")
  H.eq(t[1].y, 4.5, "table reference source field")
end

do
  local a = ffi.new("F332_Item[5]", {{x = 1}, {x = 2}, {x = 3}, {x = 4}})
  local t = ffi.array_totable(a, 2, 1)
  H.eq(#t, 2, "struct offset length")
  H.eq(t[1].x, 2, "struct offset first")
  H.eq(t[2].x, 3, "struct offset second")
  local p = ffi.cast("F332_Item *", a)
  H.eq(ffi.array_totable(p, 1, 3)[1].x, 4, "pointer offset")
end

do
  local a = ffi.new("F332_Item[2]", {{x = 1}, {x = 2}})
  local t = ffi.array_totable(a)
  t[1].x = 77
  H.eq(a[0].x, 77, "reference writes source")
  H.raises(function () ffi.array_number_table(a) end, "not numeric")
end

print("ffi/332_aggregate_totable ok")
