-- ffi/630_ffi_errno_cdata_types.lua -- ffi.errno with non-int cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  ffi.errno(ffi.cast("_Bool", true))
  H.eq(ffi.errno(), 1, "bool cdata")
end

do
  ffi.errno(ffi.cast("double", 2.5))
  H.eq(ffi.errno(), 2, "double cdata truncates")
end

do
  H.raises(function () ffi.errno(ffi.cast("int *", 0)) end,
           "errno must be a number")
  H.eq(ffi.errno(), 2, "pointer rejection preserves value")
end

do
  ffi.errno(ffi.cast("unsigned int", 7))
  H.eq(ffi.errno(), 7, "unsigned cdata")
end

do
  ffi.errno(ffi.cast("long long", -5))
  H.eq(ffi.errno(), -5, "long long cdata")
end

print("ffi/630_ffi_errno_cdata_types ok")
