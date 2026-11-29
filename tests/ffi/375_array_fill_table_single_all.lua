-- ffi/375_array_fill_table_single_all.lua -- one-element table scalar fills
-- use the direct path for any table source.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      return k + 6
    end,
  })
  local a = ffi.new("int[1]")
  ffi.array_fill(a, t, 1)
  H.eq(a[0], 7, "metatable single value")
  H.eq(n, 1, "metatable single lookup")
end

do
  local a = ffi.new("int[1]")
  ffi.array_fill(a, {ffi.new("int", 9)}, 1)
  H.eq(a[0], 9, "cdata scalar table value")
end

do
  local a = ffi.new("int[1]", {5})
  H.raises(function () ffi.array_fill(a, {"bad"}, 1) end,
           "cannot convert string")
  H.eq(a[0], 5, "invalid table value atomic")
end

do
  local a = ffi.new("int[3]", {9, 9, 9})
  ffi.array_fill(a, {4}, 1, 2)
  H.eq(a[1], 9, "single table offset start")
  H.eq(a[2], 4, "single table offset value")
end

do
  local a = ffi.new("double[1]")
  ffi.array_fill(a, {1.5}, 1)
  H.eq(a[0], 1.5, "plain single table double")
end

print("ffi/375_array_fill_table_single_all ok")
