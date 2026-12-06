-- ffi/498_ffi_64bit_edges.lua -- signed/unsigned 64-bit boundaries.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local v = ffi.cast("int64_t", -9223372036854775808)
  H.eq(tostring(v), "-9223372036854775808LL", "int64 min")
end

do
  local v = ffi.cast("uint64_t", -1)
  H.eq(tostring(v), "18446744073709551615ULL", "uint64 max")
end

do
  local v = ffi.cast("uint64_t", 18446744073709551615)
  H.eq(tonumber(v), 0, "out-of-range double normalizes")
end

do
  local v = ffi.cast("uint64_t", 0)
  v = v - 1
  H.eq(tostring(v), "18446744073709551615ULL", "uint64 wrap subtract")
end

do
  local a = ffi.cast("int64_t", -9223372036854775808)
  local b = ffi.cast("int64_t", a - 1)
  H.eq(tostring(b), "9223372036854775807LL", "int64 min wrap")
end

print("ffi/498_ffi_64bit_edges ok")
