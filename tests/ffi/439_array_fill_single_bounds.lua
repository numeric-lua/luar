-- ffi/439_array_fill_single_bounds.lua -- boundary offsets for one-element
-- strided fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, {9}, 1, 2, 0, 1)
  H.eq(a[2], 9, "last slot positive")
end

do
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, {9}, 1, 2, 0, -1)
  H.eq(a[2], 9, "last slot negative")
end

do
  local a = ffi.new("int[3]", {7, 7, 7})
  H.raises(function () ffi.array_fill(a, {9}, 1, 3, 0, 1) end,
           "range exceeds array")
  H.eq(a[0], 7, "past end atomic")
end

do
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, {9}, 0, 3, 0, 1)
  H.eq(a[0], 7, "zero count no-op")
  H.eq(a[2], 7, "zero count tail")
end

do
  local a = ffi.new("int[2]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(p, {9}, 1, nil, 0, -2) end,
           "offset required for a negative pointer step")
end

print("ffi/439_array_fill_single_bounds ok")
