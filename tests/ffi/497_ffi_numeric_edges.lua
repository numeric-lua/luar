-- ffi/497_ffi_numeric_edges.lua -- integer/float cast boundaries.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local v = ffi.cast("int64_t", 9223372036854775807)
  H.eq(tostring(v), "9223372036854775807LL", "int64 max")
end

do
  local v = ffi.cast("uint64_t", -1)
  H.eq(tonumber(v), 18446744073709551615, "uint64 wrap")
end

do
  local v = ffi.cast("int", 0 / 0)
  H.eq(v, 0, "NaN to int")
end

do
  local v = ffi.cast("int", math.huge)
  H.eq(v, 0, "inf to int")
end

do
  local v = ffi.cast("int8_t", 130)
  H.eq(v, -126, "int8 narrowing")
end

print("ffi/497_ffi_numeric_edges ok")
