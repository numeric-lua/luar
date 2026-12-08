-- ffi/507_ffi_cdata_arith.lua -- arithmetic on scalar and pointer cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local a = ffi.cast("int64_t", 5)
  H.eq(tostring(a + 2), "7LL", "int64 add")
  H.eq(tostring(a - 7), "-2LL", "int64 subtract")
end

do
  local b = ffi.cast("uint64_t", 5)
  H.eq(tostring(b * 2), "10ULL", "uint64 multiply")
end

do
  local d = ffi.new("double", 1.5)
  local a = ffi.cast("int64_t", 5)
  H.eq(tostring(d + a), "6LL", "double plus int64")
end

do
  local arr = ffi.new("int[4]")
  local p = ffi.cast("int *", arr)
  H.eq((p + 2) - p, 2, "pointer difference")
end

do
  local arr = ffi.new("int[4]", {1, 2, 3, 4})
  local p = ffi.cast("int *", arr)
  H.eq((p + 3)[0], 4, "pointer offset read")
end

print("ffi/507_ffi_cdata_arith ok")
