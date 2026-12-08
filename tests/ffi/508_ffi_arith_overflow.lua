-- ffi/508_ffi_arith_overflow.lua -- integer wraparound and promotion.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local max = ffi.cast("int64_t", 9223372036854775807)
  H.eq(tostring(max + 1), "-9223372036854775808LL", "int64 max wrap")
end

do
  local min = ffi.cast("int64_t", -9223372036854775808)
  H.eq(tostring(min - 1), "9223372036854775807LL", "int64 min wrap")
end

do
  local z = ffi.cast("uint64_t", 0)
  H.eq(tostring(z - 1), "18446744073709551615ULL", "uint64 wrap")
end

do
  local i = ffi.cast("int32_t", 2147483647)
  H.eq(tostring(i + 1), "2147483648LL", "int32 promotes")
end

do
  local a = ffi.cast("int64_t", -7)
  H.eq(tostring(a / 2), "-3LL", "negative division truncates")
end

print("ffi/508_ffi_arith_overflow ok")
