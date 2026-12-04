-- tests/ffi/467_ffi_new_convert.lua -- ffi.new conversion matrix.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/467_ffi_new_convert: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")

H.eq(tonumber(ffi.new("bool", true)), 1)
H.eq(tonumber(ffi.new("bool", false)), 0)
H.eq(tonumber(ffi.new("bool", 0)), 0, "scalar zero converts to false")
H.eq(tonumber(ffi.new("bool", 2)), 1)
H.eq(tonumber(ffi.new("bool", -1)), 1)
H.check(not (ffi.new("bool", true) == true),
        "a scalar bool cdata does not compare equal to a Lua boolean")

H.eq(tonumber(ffi.new("uint8_t", 300)), 44)
H.eq(tonumber(ffi.new("uint8_t", -1)), 255)
H.eq(tonumber(ffi.new("uint8_t", 255)), 255)
H.eq(tonumber(ffi.new("uint8_t", -129)), 127)
H.eq(tonumber(ffi.new("int8_t", 200)), -56)
H.eq(tonumber(ffi.new("int8_t", 255)), -1)
H.eq(tonumber(ffi.new("int8_t", -129)), 127)
H.eq(tonumber(ffi.new("uint16_t", 65537)), 1)
H.eq(tonumber(ffi.new("int16_t", 65535)), -1)
H.eq(tonumber(ffi.new("uint32_t", -1)), 4294967295)
H.eq(tonumber(ffi.new("int32_t", 2147483647)), 2147483647)
H.eq(tonumber(ffi.new("int32_t", -2147483648)), -2147483648)

H.eq(tonumber(ffi.new("int", 3.9)), 3)
H.eq(tonumber(ffi.new("int", -3.9)), -3)
H.eq(tonumber(ffi.new("int", 2.5)), 2)
H.eq(tonumber(ffi.new("int", -2.5)), -2)
H.eq(tonumber(ffi.new("double", 7)), 7)
H.eq(tostring(ffi.new("int64_t", -1)), "-1LL")
H.eq(tostring(ffi.new("int64_t", 9007199254740992)), "9007199254740992LL")

local a = ffi.new("int[4]", { 1, 2 })
H.check(a[0] == 1 and a[1] == 2 and a[2] == 0 and a[3] == 0,
        "missing array initializers are zero")
local ba = ffi.new("bool[4]", { true, false, 1, 0 })
H.check(ba[0] == true and ba[1] == false and ba[2] == true and ba[3] == false,
        "bool array initializer: numbers use bit zero")
local ua = ffi.new("uint8_t[3]", { 300, -1, 1.9 })
H.check(ua[0] == 44 and ua[1] == 255 and ua[2] == 1,
        "array initializers narrow like scalar initializers")

local s = ffi.new("struct { int a; double b; }", 3, 2.5)
H.eq(s.a, 3)
H.eq(tonumber(s.b), 2.5)
local t = ffi.new("struct { uint8_t a; int64_t b; bool c; }", 300, -5, 0)
H.eq(tonumber(t.a), 44)
H.eq(tostring(t.b), "-5LL")
H.check(t.c == false, "bool struct member from number 0 is false")

local nested = ffi.new("int[2][2]", {{ 1, 2 }, { 3, 4 }})
H.check(nested[0][0] == 1 and nested[0][1] == 2 and
        nested[1][0] == 3 and nested[1][1] == 4,
        "nested table initializers fill multidimensional arrays")

H.raises(function () return ffi.new("bool", nil) end, "convert")
H.raises(function () return ffi.new("int64_t", "9007199254740993") end,
         "convert")
H.raises(function () return ffi.new("int", "42") end)
H.raises(function () return ffi.new("int[2]", { 1, 2, 3 }) end)
print("ffi/467_ffi_new_convert ok")
