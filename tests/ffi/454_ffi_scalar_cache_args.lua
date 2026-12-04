-- ffi/454_ffi_scalar_cache_args.lua -- one-argument scalar cache conversions.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
]]

do
  H.eq(ffi.C.abs(ffi.cast("int8_t", -5)), 5, "int8 argument")
end

do
  H.eq(ffi.C.abs(ffi.cast("int64_t", -6)), 6, "int64 argument")
end

do
  H.eq(ffi.C.abs(ffi.cast("uint32_t", 7)), 7, "uint32 argument")
end

do
  H.eq(ffi.C.abs(5.9), 5, "double argument truncation")
end

do
  H.raises(function () ffi.C.abs({}) end, "cannot convert")
  H.eq(ffi.C.abs(-8), 8, "scalar cache recovery")
end

print("ffi/454_ffi_scalar_cache_args ok")
