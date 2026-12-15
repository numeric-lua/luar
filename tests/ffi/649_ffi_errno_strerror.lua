-- ffi/649_ffi_errno_strerror.lua -- errno preserved across strerror.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "char *strerror (int);")

do
  ffi.errno(5)
  local s = ffi.C.strerror(5)
  H.check(s ~= nil, "strerror result")
  H.eq(ffi.string(s), ffi.string(ffi.C.strerror(5)), "stable message")
  H.eq(ffi.errno(), 5, "errno preserved")
end

do
  H.eq(ffi.errno(11), 5, "setter returns preserved")
  H.eq(ffi.errno(), 11, "new errno")
end

do
  H.eq(ffi.errno(0), 11, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/649_ffi_errno_strerror ok")
