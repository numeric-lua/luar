-- ffi/634_ffi_errno_return_trunc.lua -- previous errno return with truncation.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  ffi.errno(9)
  H.eq(ffi.errno(4294967297), 9, "old value returned")
  H.eq(ffi.errno(), 1, "new value truncated")
end

do
  H.eq(ffi.errno(5), 1, "returns previous truncated value")
  H.eq(ffi.errno(), 5, "updated value")
end

do
  H.eq(ffi.errno(nil), 5, "nil gets value")
  H.eq(ffi.errno(), 5, "value unchanged")
end

do
  H.raises(function () ffi.errno({}) end, "errno must be a number")
  H.eq(ffi.errno(), 5, "invalid setter preserves value")
end

do
  H.eq(ffi.errno(-1), 5, "negative setter returns old")
  H.eq(ffi.errno(), -1, "negative stored")
end

print("ffi/634_ffi_errno_return_trunc ok")
