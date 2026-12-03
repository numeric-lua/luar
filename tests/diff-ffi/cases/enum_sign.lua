-- diff-ffi/enum_sign.lua -- enum signedness follows the C underlying type.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
enum Neg { NEG = -1, ZERO = 0, POS = 5 };
enum Big { BIG = 2147483648 };
enum Max { MAXV = 4294967295 };
]]
print(tostring(ffi.new("enum Neg", -1)))
print(n(tonumber(ffi.new("enum Neg", -1))))
print(n(tonumber(ffi.cast("enum Neg", 4294967295))))
print(n(tonumber(ffi.new("enum Big", 2147483648))))
print(n(tonumber(ffi.new("enum Max", 4294967295))))
print(n(tonumber(ffi.cast("int", ffi.new("enum Neg", -1)))))
print(n(ffi.sizeof("enum Neg")))
local array = ffi.new("enum Neg[2]")
array[0] = -1
array[1] = 5
print(n(tonumber(array[0])), n(tonumber(array[1])))
print(n(ffi.C.NEG), n(ffi.C.BIG))
local value = ffi.new("enum Neg", -1)
print(n(tonumber(value + 1)))
print(ffi.istype("enum Neg", value) and "true" or "false")
