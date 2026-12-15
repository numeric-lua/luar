-- ffi/641_ffi_errno_strtol.lua -- ERANGE from strtol is visible.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "long strtol (const char *, char **, int);"

do
  ffi.errno(0)
  local v = ffi.C.strtol("999999999999999999999999999999", nil, 10)
  H.check(v > 0, "overflow saturates positive")
  H.eq(ffi.errno(), 34, "ERANGE visible")
end

do
  H.eq(ffi.errno(7), 34, "setter returns ERANGE")
  H.eq(ffi.errno(), 7, "new errno")
end

do
  ffi.errno(0)
  local v = ffi.C.strtol("123", nil, 10)
  H.eq(v, 123, "valid conversion")
  H.eq(ffi.errno(), 0, "valid conversion leaves errno")
end

do
  H.eq(ffi.errno(0), 0, "setter returns current zero")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/641_ffi_errno_strtol ok")
