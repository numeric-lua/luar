-- ffi/501_ffi_tonumber_types.lua -- tonumber on enum/bool/char/pointer.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
enum F501E { F501_A = 5 };
]]

do H.eq(tonumber(ffi.cast("enum F501E", 5)), 5, "enum") end
do H.eq(tonumber(ffi.cast("_Bool", true)), 1, "bool") end
do H.eq(tonumber(ffi.cast("char", 65)), 65, "char") end
do H.eq(tonumber(ffi.cast("void *", 0)), nil, "null pointer") end
do H.eq(tonumber({}), nil, "table has no number") end

print("ffi/501_ffi_tonumber_types ok")
