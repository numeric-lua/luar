-- ffi/325_array_fill_number.lua -- repeated scalar sources for array_fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("double[4]")
  H.eq(ffi.array_fill(a, 1.5), a, "number returns destination")
  H.eq(a[0], 1.5, "double first")
  H.eq(a[3], 1.5, "double last")
end

do
  local a = ffi.new("int64_t[3]")
  ffi.array_fill(a, -7)
  H.check(a[0] == ffi.new("int64_t", -7), "int64 first")
  H.check(a[2] == ffi.new("int64_t", -7), "int64 last")
end

do
  local a = ffi.new("_Bool[3]")
  ffi.array_fill(a, true)
  H.eq(a[0], true, "bool first")
  H.eq(a[2], true, "bool last")
  ffi.array_fill(a, 0)
  H.eq(a[1], false, "bool zero")
end

do
  local a = ffi.new("int32_t[5]", {9, 9, 9, 9, 9})
  ffi.array_fill(a, 4, 2, 1)
  H.eq(a[0], 9, "count offset start")
  H.eq(a[1], 4, "count offset first")
  H.eq(a[2], 4, "count offset second")
  H.eq(a[3], 9, "count offset tail")
end

do
  local a = ffi.new("int32_t[2]")
  local p = ffi.cast("int32_t *", a)
  H.raises(function () ffi.array_fill(p, 1) end, "count required")
  H.raises(function () ffi.array_fill(a, 1, 3) end, "count exceeds array")
  H.raises(function () ffi.array_fill(a, 1, 1, -1) end,
           "offset must be non%-negative")
  H.raises(function () ffi.array_fill(ffi.cast("int32_t *", 0), 1, 1) end,
           "NULL pointer")
  H.eq(ffi.array_fill(ffi.cast("int32_t *", 0), 1, 0), ffi.cast("int32_t *", 0),
       "zero count NULL destination")
end

print("ffi/325_array_fill_number ok")
