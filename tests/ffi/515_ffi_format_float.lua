-- ffi/515_ffi_format_float.lua -- float formats require tonumber conversion.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local d = ffi.new("double", 1.5)

do H.eq(string.format("%f", tonumber(d)), "1.500000", "%f") end
do H.eq(string.format("%.2f", tonumber(d)), "1.50", "%.2f") end
do H.eq(string.format("%e", tonumber(d)), "1.500000e+00", "%e") end
do H.eq(string.format("%.3g", tonumber(d)), "1.5", "%g") end

do
  H.raises(function () string.format("%f", d) end, "number expected")
end

print("ffi/515_ffi_format_float ok")
