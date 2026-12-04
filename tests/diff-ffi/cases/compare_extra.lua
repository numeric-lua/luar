-- diff-ffi/compare_extra.lua -- int64/uint64, enum and pointer comparisons.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
enum Color { RED = 0, GREEN = 1, BLUE = 7 };
enum Signed { NEG_ONE = -1, ZERO = 0, FORTY = 40 };
]]

-- int64 cdata against Lua numbers (integral values only).
local i5 = ffi.new("int64_t", 5)
local im5 = ffi.new("int64_t", -5)
print("i64-eq", b(i5 == 5), b(i5 ~= 6), b(i5 == 5.0))
print("i64-ord", b(i5 < 6), b(i5 <= 5), b(i5 > 4), b(i5 >= 5))
print("i64-neg", b(im5 < 0), b(im5 > -6), b(im5 == -5), b(im5 < -4))
print("i64-i64", b(i5 < ffi.new("int64_t", 6)),
      b(i5 == ffi.new("int64_t", 5)), b(i5 > im5))
print("i64-wide", b(ffi.new("int64_t", 1099511627776) > 1099511627775),
      b(ffi.new("int64_t", 1099511627776) == 1099511627776))
print("i64-cast", b(ffi.cast("int64_t", 42) == 42), n(ffi.cast("int64_t", 42)))

-- uint64 cdata against Lua numbers.
local u0 = ffi.new("uint64_t", 0)
local u5 = ffi.new("uint64_t", 5)
print("u64-eq", b(u0 == 0), b(u5 == 5), b(u5 ~= 4))
print("u64-ord", b(u5 < 6), b(u5 <= 5), b(u5 > 4), b(u5 >= 5))
print("u64-wide", b(ffi.new("uint64_t", 1099511627776) > 1099511627775),
      b(ffi.new("uint64_t", 1099511627776) == 1099511627776))
print("u64-u64", b(u0 < u5), b(u5 == ffi.new("uint64_t", 5)))

-- Enum cdata compares with integers and with other enum cdata.
print("enum-eq", b(ffi.new("enum Color", 7) == 7),
      b(ffi.new("enum Color", 7) == ffi.new("enum Color", 7)),
      b(ffi.new("enum Color", 0) ~= 1))
print("enum-ord", b(ffi.new("enum Color", 1) < 7),
      b(ffi.new("enum Color", 7) > 1),
      b(ffi.new("enum Color", 7) <= ffi.new("enum Color", 7)))
print("enum-neg", b(ffi.new("enum Signed", -1) == -1),
      b(ffi.new("enum Signed", -1) < 0),
      b(ffi.new("enum Signed", 40) > 0))

-- Pointers into the same array: equality, ordering and differences.
local arr = ffi.new("int[4]", { 10, 20, 30, 40 })
local p0 = arr
local p1 = arr + 1
local p3 = arr + 3
print("ptr-eq", b(p0 == arr), b(p1 == arr + 1), b(p1 ~= arr + 2),
      b(p0 ~= p1))
print("ptr-ord", b(p0 < p1), b(p1 > p0), b(p3 >= p1), b(p1 <= p3))
print("ptr-diff", n(p3 - p0), n(p1 - p3))
print("ptr-null", b(ffi.cast("int *", 0) == nil),
      b(ffi.cast("int *", 0) == ffi.NULL), b(p0 ~= nil))
local c1 = ffi.cast("const int *", p1)
print("ptr-cast", b(c1 == p1), b(c1 >= p0), b(c1 < p3))
