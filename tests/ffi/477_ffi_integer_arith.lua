-- tests/ffi/477_ffi_integer_arith.lua -- integer cdata arithmetic:
-- 64-bit wraparound for +,-,*, 32-bit narrowing wraparound, and
-- division/modulo signs.  Comparisons go through tonumber.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function c (t, v) return ffi.new(t, v) end

-- 32-bit cdata arithmetic produces a 64-bit result; the 32-bit wrap happens
-- when the result is narrowed with ffi.cast.
local i32max = c("int32_t", 2147483647)
local i32min = c("int32_t", -2147483648)
H.eq(tonumber(i32max + 1), 2147483648, "int32 addition is 64-bit")
H.eq(tonumber(ffi.cast("int32_t", i32max + 1)), -2147483648,
     "int32 addition narrows with wraparound")
H.eq(tonumber(i32min - 1), -2147483649, "int32 subtraction is 64-bit")
H.eq(tonumber(ffi.cast("int32_t", i32min - 1)), 2147483647,
     "int32 subtraction narrows with wraparound")
H.eq(tonumber(c("int32_t", 65536) * c("int32_t", 65536)), 4294967296,
     "int32 multiplication is 64-bit")
H.eq(tonumber(ffi.cast("int32_t", c("int32_t", 65536) *
                                  c("int32_t", 65536))), 0,
     "int32 multiplication narrows with wraparound")
H.eq(tonumber(ffi.cast("int32_t", c("int32_t", 2) *
                                  c("int32_t", 1073741824))), -2147483648,
     "int32 multiplication wraps at the sign bit")

local u32max = c("uint32_t", 4294967295)
H.eq(tonumber(u32max + 1), 4294967296, "uint32 addition is 64-bit")
H.eq(tonumber(ffi.cast("uint32_t", u32max + 1)), 0,
     "uint32 addition narrows with wraparound")
H.eq(tonumber(c("uint32_t", 0) - 1), -1, "uint32 subtraction is 64-bit")
H.eq(tonumber(ffi.cast("uint32_t", c("uint32_t", 0) - 1)), 4294967295,
     "uint32 zero minus one wraps")
H.eq(tonumber(ffi.cast("uint32_t", c("uint32_t", 3) - 5)), 4294967294,
     "uint32 subtraction wraps")
H.eq(tonumber(c("uint32_t", 65536) * c("uint32_t", 65536)), 4294967296,
     "uint32 multiplication is 64-bit")
H.eq(tonumber(ffi.cast("uint32_t", c("uint32_t", 65536) *
                                  c("uint32_t", 65536))), 0,
     "uint32 multiplication narrows with wraparound")

-- 64-bit operations wrap inside the arithmetic itself.
local half62 = c("int64_t", 4611686018427387904)
local min64 = half62 + half62
local one64 = c("int64_t", 1)
H.eq(tonumber(min64), -9223372036854775808, "int64 addition reaches INT64_MIN")
H.eq(tonumber(min64 + min64), 0, "int64 INT64_MIN plus itself wraps to zero")
H.eq(tonumber(min64 - one64 + one64), -9223372036854775808,
     "int64 INT64_MIN minus one wraps through INT64_MAX")
H.eq(tonumber(c("int64_t", 0) - half62 - half62), -9223372036854775808,
     "int64 subtraction reaches INT64_MIN")
H.eq(tonumber(half62 * 2), -9223372036854775808,
     "int64 multiplication wraps to INT64_MIN")
H.eq(tonumber(half62 * 4), 0, "int64 multiplication wraps to zero")

local u64 = c("uint64_t", 4294967296)
local umax64 = c("uint64_t", 0) - c("uint64_t", 1)
H.eq(tonumber(u64 + u64), 8589934592, "uint64 addition")
H.eq(tonumber(umax64 % 2), 1, "uint64 maximum is odd")
H.eq(tonumber(umax64 + 1), 0, "uint64 maximum plus one wraps to zero")
H.eq(tonumber(umax64 + 2), 1, "uint64 maximum plus two wraps to one")
H.eq(tonumber(umax64 - umax64), 0, "uint64 maximum minus itself")
H.eq(tonumber(u64 * u64), 0, "uint64 multiplication wraps to zero")

-- Division truncates toward zero; modulo takes the dividend's sign.
H.eq(tonumber(c("int32_t", -7) / 2), -3, "int32 negative division")
H.eq(tonumber(c("int32_t", -7) % 2), -1, "int32 negative modulo")
H.eq(tonumber(c("int32_t", 7) / -2), -3, "int32 negative divisor division")
H.eq(tonumber(c("int32_t", 7) % -2), 1, "int32 negative divisor modulo")
H.eq(tonumber(c("int32_t", -7) / -2), 3, "int32 double negative division")
H.eq(tonumber(c("int32_t", -7) % -2), -1, "int32 double negative modulo")
H.eq(tonumber(c("int64_t", -7) / 2), -3, "int64 negative division")
H.eq(tonumber(c("int64_t", -7) % 2), -1, "int64 negative modulo")
H.eq(tonumber(c("int64_t", 7) / -2), -3, "int64 negative divisor division")
H.eq(tonumber(c("int64_t", 7) % -2), 1, "int64 negative divisor modulo")
H.eq(tonumber(c("int64_t", -7) / -2), 3, "int64 double negative division")
H.eq(tonumber(c("int64_t", -7) % -2), -1, "int64 double negative modulo")
H.eq(tonumber(u32max / 2), 2147483647, "uint32 division")
H.eq(tonumber(u32max % 2), 1, "uint32 modulo")
H.eq(tonumber(c("uint32_t", 7) / 2), 3, "uint32 small division")
H.eq(tonumber(c("uint32_t", 7) % 2), 1, "uint32 small modulo")
H.eq(tonumber(u64 / 2), 2147483648, "uint64 division")
H.eq(tonumber(u64 % 3), 1, "uint64 modulo")
H.eq(tonumber(umax64 / u64), 4294967295, "uint64 maximum division")
H.eq(tonumber(umax64 % u64), 4294967295, "uint64 maximum modulo")
H.eq(tonumber(umax64 % 2), 1, "uint64 maximum odd remainder")

print("ffi/477_ffi_integer_arith ok")
