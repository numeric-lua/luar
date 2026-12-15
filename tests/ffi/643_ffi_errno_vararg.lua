-- ffi/643_ffi_errno_vararg.lua -- errno across a variadic libc call.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "int snprintf (char *, size_t, const char *, ...);")
local buf = ffi.new("char[16]")

do
  ffi.errno(55)
  local n = ffi.C.snprintf(buf, 16, "%d", ffi.cast("int", 7))
  H.eq(n, 1, "snprintf length")
  H.eq(ffi.errno(), 55, "snprintf preserves errno")
end

do
  H.eq(ffi.errno(66), 55, "setter returns preserved")
  H.eq(ffi.errno(), 66, "new errno")
end

do
  ffi.errno(0)
  local n = ffi.C.snprintf(buf, 16, "%s", "ab")
  H.eq(n, 2, "string snprintf")
  H.eq(ffi.errno(), 0, "zero errno preserved")
end

do
  H.eq(ffi.errno(0), 0, "reset returns current zero")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/643_ffi_errno_vararg ok")
