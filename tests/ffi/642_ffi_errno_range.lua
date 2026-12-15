-- ffi/642_ffi_errno_range.lua -- ERANGE saturation for strtol/strtod.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
long strtol (const char *, char **, int);
double strtod (const char *, char **);
]]

do
  ffi.errno(0)
  local v = ffi.C.strtol("-999999999999999999999999", nil, 10)
  H.eq(v, math.mininteger, "negative overflow saturates")
  H.eq(ffi.errno(), 34, "negative ERANGE")
end

do
  ffi.errno(0)
  local d = ffi.C.strtod("1e999", nil)
  H.check(d > 1e300, "strtod overflow is huge")
  H.eq(ffi.errno(), 34, "strtod ERANGE")
end

do
  H.eq(ffi.errno(5), 34, "setter returns ERANGE")
  H.eq(ffi.errno(), 5, "new errno")
end

do
  ffi.errno(0)
  H.eq(ffi.C.strtol("42", nil, 10), 42, "valid strtol")
  H.eq(ffi.errno(), 0, "valid leaves errno")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/642_ffi_errno_range ok")
