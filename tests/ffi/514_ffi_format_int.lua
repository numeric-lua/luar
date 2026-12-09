-- ffi/514_ffi_format_int.lua -- integer format specifiers with cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local a = ffi.cast("int64_t", 255)

do
  H.eq(string.format("%d", a), "255", "%d")
  H.eq(string.format("%i", a), "255", "%i")
end

do H.eq(string.format("%x", a), "ff", "%x") end
do H.eq(string.format("%o", a), "377", "%o") end
do H.eq(string.format("%u", a), "255", "%u") end

do
  H.raises(function () string.format("%c", a) end, "number expected")
end

print("ffi/514_ffi_format_int ok")
