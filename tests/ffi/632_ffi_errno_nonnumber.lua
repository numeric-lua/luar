-- ffi/632_ffi_errno_nonnumber.lua -- strings and booleans are rejected.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.errno(7)

do
  H.raises(function () ffi.errno("5") end, "errno must be a number")
end

do
  H.raises(function () ffi.errno(true) end, "errno must be a number")
end

do
  H.raises(function () ffi.errno(false) end, "errno must be a number")
end

do
  H.eq(ffi.errno(), 7, "rejections preserve value")
  H.eq(ffi.errno(nil), 7, "nil getter")
end

do
  ffi.errno(4)
  H.eq(ffi.errno(), 4, "valid integer")
end

print("ffi/632_ffi_errno_nonnumber ok")
