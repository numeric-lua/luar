-- tests/ffi/473_ffi_compare_extra.lua -- int64/uint64, enum and pointer
-- comparisons with Lua numbers.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/473_ffi_compare_extra: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")

ffi.cdef[[
enum CmpColor { CMP_RED = 0, CMP_GREEN = 1, CMP_BLUE = 7 };
enum CmpSigned { CMP_NEG = -1, CMP_ZERO = 0, CMP_FORTY = 40 };
]]

-- int64 cdata against Lua numbers (integral values only).
local i5 = ffi.new("int64_t", 5)
local im5 = ffi.new("int64_t", -5)
H.check(i5 == 5, "int64 equals a Lua number")
H.check(i5 ~= 6, "int64 differs from another Lua number")
H.check(i5 == 5.0, "int64 equals an integral float")
H.check(i5 < 6 and i5 <= 5 and i5 > 4 and i5 >= 5,
        "int64 ordering against Lua numbers")
H.check(im5 < 0 and im5 > -6 and im5 == -5 and im5 < -4,
        "negative int64 ordering")
H.check(i5 < ffi.new("int64_t", 6), "int64 against a larger int64")
H.check(i5 == ffi.new("int64_t", 5), "int64 equality")
H.check(i5 > im5, "signed int64 ordering")
H.check(ffi.new("int64_t", 1099511627776) > 1099511627775,
        "int64 above 32 bits")
H.check(ffi.new("int64_t", 1099511627776) == 1099511627776,
        "int64 equality above 32 bits")
H.check(ffi.cast("int64_t", 42) == 42, "cast int64 equality")
H.eq(tonumber(ffi.cast("int64_t", 42)), 42, "cast int64 value")

-- uint64 cdata against Lua numbers.
local u0 = ffi.new("uint64_t", 0)
local u5 = ffi.new("uint64_t", 5)
H.check(u0 == 0, "uint64 zero")
H.check(u5 == 5 and u5 ~= 4, "uint64 equality")
H.check(u5 < 6 and u5 <= 5 and u5 > 4 and u5 >= 5,
        "uint64 ordering against Lua numbers")
H.check(ffi.new("uint64_t", 1099511627776) > 1099511627775,
        "uint64 above 32 bits")
H.check(ffi.new("uint64_t", 1099511627776) == 1099511627776,
        "uint64 equality above 32 bits")
H.check(u0 < u5 and u5 == ffi.new("uint64_t", 5), "uint64 against uint64")

-- Enums compare with integers and with other enum cdata.
local blue = ffi.new("enum CmpColor", 7)
H.check(blue == 7, "enum equals its integer value")
H.check(blue == ffi.new("enum CmpColor", 7), "enum equality")
H.check(ffi.new("enum CmpColor", 0) ~= 1, "enum inequality")
H.check(ffi.new("enum CmpColor", 1) < 7, "enum ordering against a number")
H.check(blue > 1, "enum ordering, larger value")
H.check(blue <= ffi.new("enum CmpColor", 7), "enum ordering against an enum")
local neg = ffi.new("enum CmpSigned", -1)
H.check(neg == -1 and neg < 0, "negative enum value")
H.check(ffi.new("enum CmpSigned", 40) > 0, "positive enum value")

-- Pointers into the same array: equality, ordering and differences.
local arr = ffi.new("int[4]", { 10, 20, 30, 40 })
local p0 = arr
local p1 = arr + 1
local p3 = arr + 3
H.check(p0 == arr, "array pointer equals its base")
H.check(p1 == arr + 1 and p1 ~= arr + 2, "pointer equality")
H.check(p0 ~= p1, "adjacent pointers differ")
H.check(p0 < p1 and p1 > p0, "pointer ordering inside one array")
H.check(p3 >= p1 and p1 <= p3, "pointer ordering at the end of the array")
H.eq(tonumber(p3 - p0), 3, "pointer difference")
H.eq(tonumber(p1 - p3), -2, "negative pointer difference")
H.check(ffi.cast("int *", 0) == nil, "a NULL pointer equals nil")
H.check(ffi.cast("int *", 0) == ffi.NULL, "a NULL pointer equals ffi.NULL")
H.check(p0 ~= nil, "a live pointer is not nil")
local c1 = ffi.cast("const int *", p1)
H.check(c1 == p1, "const-qualified pointer equality")
H.check(c1 >= p0 and c1 < p3, "const-qualified pointer ordering")

print("ffi/473_ffi_compare_extra ok")
