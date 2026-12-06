-- ffi/500_ffi_tonumber.lua -- tonumber on scalar cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do H.eq(tonumber(ffi.cast("int32_t", -5)), -5, "int32") end
do H.eq(tonumber(ffi.cast("uint32_t", 7)), 7, "uint32") end
do H.eq(tonumber(ffi.cast("int64_t", -123)), -123, "int64") end
do H.eq(tonumber(ffi.cast("float", 1.5)), 1.5, "float") end
do H.eq(tonumber(ffi.cast("double", -2.25)), -2.25, "double") end

print("ffi/500_ffi_tonumber ok")
