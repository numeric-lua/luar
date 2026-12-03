-- diff-ffi/struct_return.lua -- a libc function returning a struct by value.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
typedef struct { int quot; int rem; } luar_diff_div_t;
luar_diff_div_t div (int numerator, int denominator);
]]
local result = ffi.C.div(7, 2)
print(n(result.quot) .. "," .. n(result.rem))
local negative = ffi.C.div(-7, 2)
print(n(negative.quot) .. "," .. n(negative.rem))
