-- ffi/349_array_fill_scalar_pattern.lua -- repeated values convert once and
-- then fill the destination pattern.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int32_t[4]", {9, 9, 9, 9})
  ffi.array_fill(a, 7, 2, 1)
  H.eq(a[0], 9, "pattern offset start")
  H.eq(a[1], 7, "pattern offset first")
  H.eq(a[2], 7, "pattern offset second")
  H.eq(a[3], 9, "pattern offset tail")
end

do
  local a = ffi.new("double[3]")
  ffi.array_fill(a, 1.5)
  H.eq(a[0], 1.5, "pattern double first")
  H.eq(a[2], 1.5, "pattern double last")
end

do
  local a = ffi.new("_Bool[3]", {true, false, true})
  ffi.array_fill(a, false)
  H.eq(a[0], false, "pattern bool first")
  H.eq(a[2], false, "pattern bool last")
end

do
  local a = ffi.new("double[2]")
  local s = ffi.new("int64_t", -7)
  ffi.array_fill(a, s)
  H.eq(a[0], -7.0, "pattern cdata conversion first")
  H.eq(a[1], -7.0, "pattern cdata conversion last")
end

do
  local a = ffi.new("int[2]", {9, 9})
  local p = ffi.cast("int *", a)
  ffi.array_fill(p, 3, 2)
  H.eq(a[0], 3, "pattern pointer first")
  H.eq(a[1], 3, "pattern pointer second")
  H.raises(function () ffi.array_fill(p, 3) end, "count required")
  H.raises(function () ffi.array_fill(a, 3, 3) end, "count exceeds array")
  H.raises(function () ffi.array_fill(a, 3, 1, 0, 1) end,
           "source offset requires an array source")
  H.eq(ffi.array_fill(a, 3, 0), a, "pattern zero count")
end

print("ffi/349_array_fill_scalar_pattern ok")
