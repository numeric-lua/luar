-- ffi/506_ffi_cdata_compare.lua -- scalar cdata comparisons with numbers.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local a = ffi.cast("int64_t", 5)
  H.eq(a == 5, true, "int64 equal")
  H.eq(a ~= 6, true, "int64 not equal")
end

do
  local a = ffi.cast("int64_t", 5)
  H.eq(a < 6, true, "int64 less")
  H.eq(a > 4, true, "int64 greater")
end

do
  local b = ffi.cast("uint64_t", 5)
  H.eq(b == 5, true, "uint64 equal")
  H.eq(b >= 5, true, "uint64 greater/equal")
end

do
  local p = ffi.cast("void *", 0)
  H.eq(p == nil, true, "null pointer is nil")
  H.eq(p == ffi.NULL, true, "null pointer is ffi.NULL")
end

do
  local p = ffi.cast("int *", 8)
  local q = ffi.cast("int *", 8)
  H.eq(p == q, true, "pointer equality")
  H.eq(p == ffi.cast("int *", 9), false, "pointer inequality")
end

print("ffi/506_ffi_cdata_compare ok")
