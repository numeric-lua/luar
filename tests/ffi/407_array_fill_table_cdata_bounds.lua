-- ffi/407_array_fill_table_cdata_bounds.lua -- cdata scalars inside table
-- sources use bounded conversions.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local d = ffi.new("double", 1e300)
  local a = ffi.new("int64_t[2]", {7, 7})
  ffi.array_fill(a, {d, d}, 2)
  H.eq(a[0], 0, "table cdata overflow first")
  H.eq(a[1], 0, "table cdata overflow second")
end

do
  local n = ffi.new("double", 0 / 0)
  local a = ffi.new("int64_t[2]", {7, 7})
  ffi.array_fill(a, {n, n}, 2)
  H.eq(a[0], 0, "table cdata NaN first")
  H.eq(a[1], 0, "table cdata NaN second")
end

do
  local m = ffi.new("double", -1.0)
  local a = ffi.new("uint64_t[2]", {7, 7})
  ffi.array_fill(a, {m, m}, 2)
  H.eq(a[0], 0, "table cdata unsigned first")
  H.eq(a[1], 0, "table cdata unsigned second")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, {2.9, 2.9}, 2)
  H.eq(a[0], 2, "table number truncation first")
  H.eq(a[1], 2, "table number truncation second")
end

do
  local d = ffi.new("double", 1e300)
  local a = ffi.new("int64_t[4]", {7, 7, 7, 7})
  ffi.array_fill(a, {d, 0, d}, 2, 0, 0, 2, 2)
  H.eq(a[0], 0, "strided table cdata first")
  H.eq(a[2], 0, "strided table cdata second")
  H.eq(a[1], 7, "strided table cdata hole")
end

print("ffi/407_array_fill_table_cdata_bounds ok")
