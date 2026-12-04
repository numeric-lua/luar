-- diff-ffi/integer_arith.lua -- integer cdata arithmetic: 64-bit wraparound
-- for +,-,*, 32-bit narrowing wraparound, and division/modulo signs.
local ffi = require("ffi")
local function n (v) return string.format("%.0f", tonumber(v)) end
local function c (t, v) return ffi.new(t, v) end

-- 32-bit cdata arithmetic produces a 64-bit result in LuaJIT.  The 32-bit
-- wrap is observed when the result is narrowed again with ffi.cast.
local i32max = c("int32_t", 2147483647)
local i32min = c("int32_t", -2147483648)
print("i32-add-wide", n(i32max + 1))
print("i32-add-wrap", n(ffi.cast("int32_t", i32max + 1)))
print("i32-sub-wide", n(i32min - 1))
print("i32-sub-wrap", n(ffi.cast("int32_t", i32min - 1)))
print("i32-mul-wide", n(c("int32_t", 65536) * c("int32_t", 65536)))
print("i32-mul-wrap",
      n(ffi.cast("int32_t", c("int32_t", 65536) * c("int32_t", 65536))))
print("i32-mul2-wide", n(c("int32_t", 2) * c("int32_t", 1073741824)))
print("i32-mul2-wrap",
      n(ffi.cast("int32_t", c("int32_t", 2) * c("int32_t", 1073741824))))

local u32max = c("uint32_t", 4294967295)
print("u32-add-wide", n(u32max + 1))
print("u32-add-wrap", n(ffi.cast("uint32_t", u32max + 1)))
print("u32-sub-wide", n(c("uint32_t", 0) - 1), n(c("uint32_t", 3) - 5))
print("u32-sub-wrap",
      n(ffi.cast("uint32_t", c("uint32_t", 0) - 1)),
      n(ffi.cast("uint32_t", c("uint32_t", 3) - 5)))
print("u32-mul-wide", n(c("uint32_t", 65536) * c("uint32_t", 65536)))
print("u32-mul-wrap",
      n(ffi.cast("uint32_t", c("uint32_t", 65536) * c("uint32_t", 65536))))

-- 64-bit operations wrap inside the arithmetic itself.
local half62 = c("int64_t", 4611686018427387904)
local min64 = half62 + half62
local one64 = c("int64_t", 1)
print("i64-add-wrap", n(min64), n(min64 + min64))
print("i64-sub-wrap", n(min64 - one64 + one64),
      n(c("int64_t", 0) - half62 - half62))
print("i64-mul-wrap", n(half62 * 2), n(half62 * 4))

local u64 = c("uint64_t", 4294967296)
local umax64 = c("uint64_t", 0) - c("uint64_t", 1)
print("u64-add-wrap", n(u64 + u64), n(umax64 + 1), n(umax64 + 2))
print("u64-sub-wrap", n(umax64 - umax64))
print("u64-mul-wrap", n(u64 * u64))

-- Division truncates toward zero; modulo takes the dividend's sign.
print("i32-div", n(c("int32_t", -7) / 2), n(c("int32_t", -7) % 2))
print("i32-div2", n(c("int32_t", 7) / -2), n(c("int32_t", 7) % -2))
print("i32-div3", n(c("int32_t", -7) / -2), n(c("int32_t", -7) % -2))
print("i64-div", n(c("int64_t", -7) / 2), n(c("int64_t", -7) % 2))
print("i64-div2", n(c("int64_t", 7) / -2), n(c("int64_t", 7) % -2))
print("i64-div3", n(c("int64_t", -7) / -2), n(c("int64_t", -7) % -2))
print("u32-div", n(u32max / 2), n(u32max % 2),
      n(c("uint32_t", 7) / 2), n(c("uint32_t", 7) % 2))
print("u64-div", n(u64 / 2), n(u64 % 3), n(umax64 / u64),
      n(umax64 % u64), n(umax64 % 2))
