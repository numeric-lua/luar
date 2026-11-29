-- ffi/360_array_fill_zero_cdata.lua -- cdata scalar zero uses memset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int64_t[3]", {1, 2, 3})
  ffi.array_fill(a, ffi.new("int64_t", 0))
  H.check(a[0] == ffi.new("int64_t", 0), "int64 cdata zero first")
  H.check(a[2] == ffi.new("int64_t", 0), "int64 cdata zero last")
end

do
  local a = ffi.new("uint64_t[2]", {1, 2})
  ffi.array_fill(a, ffi.new("uint64_t", 0))
  H.check(a[0] == ffi.new("uint64_t", 0), "uint64 cdata zero first")
  H.check(a[1] == ffi.new("uint64_t", 0), "uint64 cdata zero last")
end

do
  local a = ffi.new("double[2]", {1.5, 2.5})
  ffi.array_fill(a, ffi.new("double", 0))
  H.eq(a[0], 0.0, "double cdata zero first")
  H.eq(a[1], 0.0, "double cdata zero last")
end

do
  local a = ffi.new("_Bool[2]", {true, true})
  ffi.array_fill(a, ffi.new("_Bool", false))
  H.eq(a[0], false, "bool cdata zero first")
  H.eq(a[1], false, "bool cdata zero last")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, ffi.new("int", 0), 2, 1)
  H.eq(a[0], 9, "cdata zero offset start")
  H.eq(a[1], 0, "cdata zero offset first")
  H.eq(a[2], 0, "cdata zero offset second")
  H.eq(a[3], 9, "cdata zero offset tail")
  local b = ffi.new("int[2]", {1, 2})
  ffi.array_fill(b, ffi.new("int", 5))
  H.eq(b[0], 5, "cdata nonzero first")
  H.eq(b[1], 5, "cdata nonzero last")
end

print("ffi/360_array_fill_zero_cdata ok")
