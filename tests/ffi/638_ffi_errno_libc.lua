-- ffi/638_ffi_errno_libc.lua -- errno preservation across a libc call.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int getpid (void);"

do
  ffi.errno(55)
  local pid = ffi.C.getpid()
  H.check(pid > 0, "getpid result")
  H.eq(ffi.errno(), 55, "errno preserved across libc")
end

do
  H.eq(ffi.errno(66), 55, "setter returns preserved errno")
  H.eq(ffi.errno(), 66, "new errno")
end

do
  local pid = ffi.C.getpid()
  H.check(pid > 0, "second getpid")
  H.eq(ffi.errno(), 66, "second preservation")
end

do
  H.eq(ffi.errno(0), 66, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback still works")
  f:free()
end

print("ffi/638_ffi_errno_libc ok")
