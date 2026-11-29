-- ffi/362_array_fill_range.lua -- offset+count range checks and boundaries.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, 1, 4, 0)
  H.eq(a[0], 1, "full range first")
  H.eq(a[3], 1, "full range last")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, 2, 1, 3)
  H.eq(a[0], 9, "end range start")
  H.eq(a[3], 2, "end range last")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, nil, 1, 3)
  H.eq(a[0], 9, "zero end range start")
  H.eq(a[3], 0, "zero end range last")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  local src = ffi.new("int[1]", {5})
  ffi.array_fill(a, src, 1, 3)
  H.eq(a[0], 9, "cdata end range start")
  H.eq(a[3], 5, "cdata end range last")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, {1}, 1, 3)
  H.eq(a[0], 9, "table end range start")
  H.eq(a[3], 1, "table end range last")
  H.raises(function () ffi.array_fill(a, {1}, 2, 3) end,
           "source range exceeds table")
end

print("ffi/362_array_fill_range ok")
