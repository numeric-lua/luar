-- ffi/379_array_fill_table_aggregate_once.lua -- single aggregate table
-- values are read once, whether or not __index is present.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F379_Item;
]]

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k == 1 then return {x = 1, y = 2} end
    end,
  })
  local a = ffi.new("F379_Item[1]")
  ffi.array_fill(a, t, 1)
  H.eq(a[0].x, 1, "metatable aggregate x")
  H.eq(a[0].y, 2.0, "metatable aggregate y")
  H.eq(n, 1, "metatable aggregate one lookup")
end

do
  local s = ffi.new("F379_Item", {x = 3, y = 4.5})
  local a = ffi.new("F379_Item[2]")
  ffi.array_fill(a, {s}, 1, 1)
  H.eq(a[1].x, 3, "cdata aggregate offset x")
  H.eq(a[1].y, 4.5, "cdata aggregate offset y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {x = "bad", y = 1} end
    end,
  })
  local a = ffi.new("F379_Item[1]", {{x = 9, y = 9}})
  H.raises(function () ffi.array_fill(a, t, 1) end, "cannot convert")
  H.eq(a[0].x, 9, "aggregate error atomic x")
  H.eq(a[0].y, 9, "aggregate error atomic y")
end

do
  local a = ffi.new("int[2][2]")
  ffi.array_fill(a, {{4, 5}}, 1)
  H.eq(a[0][0], 4, "array aggregate first")
  H.eq(a[0][1], 5, "array aggregate second")
end

do
  local a = ffi.new("F379_Item[2]", {{x = 9}, {x = 9}})
  ffi.array_fill(a, {{x = 6, y = 7}}, 1, 0)
  H.eq(a[0].x, 6, "table aggregate plain")
  H.eq(a[1].x, 9, "table aggregate tail")
end

print("ffi/379_array_fill_table_aggregate_once ok")
