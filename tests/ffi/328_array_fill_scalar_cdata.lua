-- ffi/328_array_fill_scalar_cdata.lua -- repeat a cdata scalar.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int64_t[3]")
  local s = ffi.new("int64_t", 2^60)
  H.eq(ffi.array_fill(a, s), a, "scalar returns destination")
  H.check(a[0] == s, "int64 scalar first")
  H.check(a[2] == s, "int64 scalar last")
end

do
  local a = ffi.new("uint64_t[2]")
  local s = ffi.new("uint64_t", 2^63)
  ffi.array_fill(a, s)
  H.check(a[0] == s, "uint64 scalar first")
  H.check(a[1] == s, "uint64 scalar last")
end

do
  local a = ffi.new("double[3]")
  local s = ffi.new("double", 1.5)
  ffi.array_fill(a, s, 2, 1)
  H.eq(a[0], 0.0, "double scalar offset start")
  H.eq(a[1], 1.5, "double scalar first")
  H.eq(a[2], 1.5, "double scalar second")
end

do
  local a = ffi.new("int32_t[4]", {9, 9, 9, 9})
  local s = ffi.new("int64_t", -7)
  ffi.array_fill(a, s, 2, 1)
  H.eq(a[0], 9, "converted scalar start")
  H.eq(a[1], -7, "converted scalar first")
  H.eq(a[2], -7, "converted scalar second")
  H.eq(a[3], 9, "converted scalar tail")
end

do
  local a = ffi.new("int32_t[2]")
  local s = ffi.new("int32_t", 3)
  local p = ffi.cast("int32_t *", a)
  H.raises(function () ffi.array_fill(p, s) end, "count required")
  H.raises(function () ffi.array_fill(a, s, 3) end, "count exceeds array")
  H.raises(function () ffi.array_fill(a, s, 1, 2) end, "range exceeds array")
  H.raises(function () ffi.array_fill(ffi.cast("int32_t *", 0), s, 1) end,
           "NULL pointer")
end

print("ffi/328_array_fill_scalar_cdata ok")
