-- ffi/510_ffi_bitwise_types.lua -- bitwise operations across widths.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local u = ffi.cast("uint64_t", 6)
  local v = ffi.cast("uint64_t", 3)
  H.eq(tostring(u & v), "2ULL", "uint64 and")
  H.eq(tostring(u | v), "7ULL", "uint64 or")
end

do
  local i = ffi.cast("int32_t", 6)
  H.eq(tostring(i & 3), "2LL", "int32 and")
end

do
  H.eq(tostring(ffi.cast("uint64_t", 1) << 63), "9223372036854775808ULL",
       "uint64 high bit")
end

do
  local u = ffi.cast("uint64_t", 6)
  H.eq(tostring(~u), "18446744073709551609ULL", "uint64 complement")
end

do
  local i = ffi.cast("int32_t", 6)
  H.eq(tostring(~i), "-7LL", "int32 complement promotes")
end

print("ffi/510_ffi_bitwise_types ok")
