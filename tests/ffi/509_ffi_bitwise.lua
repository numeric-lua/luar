-- ffi/509_ffi_bitwise.lua -- bitwise operators on integer cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local a = ffi.cast("int64_t", 6)
local b = ffi.cast("int64_t", 3)

do H.eq(tostring(a & b), "2LL", "and") end
do H.eq(tostring(a | b), "7LL", "or") end
do H.eq(tostring(a ~ b), "5LL", "xor") end

do
  H.eq(tostring(a << 1), "12LL", "left shift")
  H.eq(tostring(a >> 1), "3LL", "right shift")
end

do H.eq(tostring(~a), "-7LL", "complement") end

print("ffi/509_ffi_bitwise ok")
