-- ffi/633_ffi_errno_return.lua -- ffi.errno returns the previous value.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.errno(9)

do H.eq(ffi.errno(5), 9, "setter returns old value") end
do H.eq(ffi.errno(), 5, "getter returns new value") end
do H.eq(ffi.errno(nil), 5, "nil getter returns value") end

do
  H.raises(function () ffi.errno("x") end, "errno must be a number")
  H.eq(ffi.errno(), 5, "failed setter did not change errno")
end

do
  H.eq(ffi.errno(5), 5, "setting same value returns it")
end

print("ffi/633_ffi_errno_return ok")
