-- ffi/433_array_fill_cdata_single_reverse.lua -- one-element cdata-array
-- sources with negative destination steps.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, src, 1, 3, 2, -2)
  H.eq(a[3], 3, "cdata reverse exact target")
  H.eq(a[1], 7, "cdata reverse exact tail")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("double[4]")
  ffi.array_fill(a, src, 1, 3, 3, -2)
  H.eq(a[3], 4.0, "cdata reverse conversion")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local p = ffi.cast("int *", src)
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, p, 1, 2, 2, -2)
  H.eq(a[2], 3, "pointer reverse single")
end

do
  local src = ffi.new("int[1]", {1})
  local a = ffi.new("int[3]")
  H.raises(function () ffi.array_fill(a, src, 1, 0, 1, -2) end,
           "source range exceeds array")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("int[1]", {7})
  H.raises(function () ffi.array_fill(a, src, 1, 1, 0, -2) end,
           "range exceeds array")
  H.eq(a[0], 7, "cdata reverse atomic")
end

print("ffi/433_array_fill_cdata_single_reverse ok")
