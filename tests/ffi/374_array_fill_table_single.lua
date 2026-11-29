-- ffi/374_array_fill_table_single.lua -- one plain-table scalar writes directly.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[2]", {9, 9})
  ffi.array_fill(a, {7}, 1, 1)
  H.eq(a[0], 9, "table single int start")
  H.eq(a[1], 7, "table single int value")
end

do
  local a = ffi.new("double[1]")
  ffi.array_fill(a, {1.5})
  H.eq(a[0], 1.5, "table single double")
end

do
  local a = ffi.new("_Bool[1]", {true})
  ffi.array_fill(a, {false})
  H.eq(a[0], false, "table single false")
end

do
  local a = ffi.new("int[3]", {9, 9, 9})
  ffi.array_fill(a, {4}, 1, 2)
  H.eq(a[1], 9, "table single offset start")
  H.eq(a[2], 4, "table single offset value")
end

do
  local t = setmetatable({}, {__index = function () return 6 end})
  local a = ffi.new("int[1]")
  ffi.array_fill(a, t, 1)
  H.eq(a[0], 6, "metatable single value")
  local b = ffi.new("int[1]", {5})
  H.raises(function () ffi.array_fill(b, {"bad"}, 1) end,
           "cannot convert string")
  H.eq(b[0], 5, "table single error atomic")
end

print("ffi/374_array_fill_table_single ok")
