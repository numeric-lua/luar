-- ffi/513_ffi_format.lua -- formatting cdata without concatenation.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local a = ffi.cast("int64_t", 5)

do
  H.raises(function () return "x" .. a end, "concatenate a cdata")
end

do
  H.raises(function () return a .. "x" end, "concatenate a cdata")
end

do H.eq(string.format("%d", a), "5", "format %d") end
do H.eq(string.format("%s", a), "5LL", "format %s") end

do
  H.eq(tostring(a), "5LL", "tostring")
  H.eq(string.format("%s", ffi.cast("uint64_t", 7)), "7ULL", "uint format")
end

print("ffi/513_ffi_format ok")
