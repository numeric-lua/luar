-- ffi/651_ffi_errno_fclose.lua -- errno across fopen/fclose success.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, [[
void *fopen (const char *, const char *);
int fclose (void *);
]])

do
  ffi.errno(11)
  local f = ffi.C.fopen("/dev/null", "r")
  H.check(f ~= nil, "fopen succeeds")
  H.eq(ffi.C.fclose(f), 0, "fclose succeeds")
  H.eq(ffi.errno(), 11, "errno preserved")
end

do
  H.eq(ffi.errno(22), 11, "setter returns preserved")
  H.eq(ffi.errno(), 22, "new errno")
end

do
  H.eq(ffi.errno(0), 22, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/651_ffi_errno_fclose ok")
