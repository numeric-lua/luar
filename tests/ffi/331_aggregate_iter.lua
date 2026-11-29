-- ffi/331_aggregate_iter.lua -- struct/union elements in array_iter/values.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F331_Item;
typedef union { int i; double d; } F331_Word;
]]

do
  local a = ffi.new("F331_Item[3]", {{x = 1, y = 1.5}, {x = 2, y = 2.5}})
  local n, sum = 0, 0
  for i, v in ffi.array_iter(a) do
    n = n + 1
    H.eq(i, n, "struct iter index")
    sum = sum + v.x
  end
  H.eq(n, 3, "struct iter count")
  H.eq(sum, 3, "struct iter fields")
end

do
  local u = ffi.new("F331_Word[2]")
  u[0].i, u[1].i = 7, 9
  local sum = 0
  for _, v in ffi.array_iter(u) do sum = sum + v.i end
  H.eq(sum, 16, "union iter fields")
end

do
  local a = ffi.new("F331_Item[2]", {{x = 4}, {x = 6}})
  local sum = 0
  for v in ffi.array_values(a) do sum = sum + v.x end
  H.eq(sum, 10, "values aggregate")
  H.eq(ffi.array_values(a)().x, 4, "manual values aggregate")
end

do
  local v
  do
    local a = ffi.new("F331_Item[1]", {{x = 42, y = 4.5}})
    local it = ffi.array_iter(a)
    local _, first = it()
    v = first
  end
  collectgarbage()
  collectgarbage()
  H.eq(v.x, 42, "reference keeps source alive")
  H.eq(v.y, 4.5, "reference source field")
end

do
  local a = ffi.new("F331_Item[4]", {{x = 1}, {x = 2}, {x = 3}, {x = 4}})
  local p = ffi.cast("F331_Item *", a)
  local sum = 0
  for _, v in ffi.array_iter(p, 2, 1) do sum = sum + v.x end
  H.eq(sum, 5, "pointer aggregate offset")
  local empty = 0
  for _ in ffi.array_values(a, 0, 4) do empty = empty + 1 end
  H.eq(empty, 0, "aggregate empty slice")
  H.raises(function () for _ in ffi.array_numbers(a) do end end,
           "not numeric")
  local t = ffi.array_totable(a, 2, 1)
  H.eq(t[1].x, 2, "aggregate totable offset")
end

print("ffi/331_aggregate_iter ok")
