-- ffi/512_ffi_unary.lua -- unary operators on cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local a = ffi.cast("int64_t", 5)
  H.eq(tostring(-a), "-5LL", "int64 negate")
end

do
  local m = ffi.cast("int64_t", -9223372036854775808)
  H.eq(tostring(-m), "-9223372036854775808LL", "int64 min negate wraps")
end

do
  local u = ffi.cast("uint64_t", 5)
  H.eq(tostring(-u), "18446744073709551611ULL", "uint64 negate wraps")
end

do
  local a = ffi.cast("int64_t", 5)
  H.eq(not a, false, "cdata is truthy")
end

do
  local d = ffi.new("double", 2.5)
  H.eq(tostring(-d), "-2LL", "double negate promotes")
end

print("ffi/512_ffi_unary ok")
