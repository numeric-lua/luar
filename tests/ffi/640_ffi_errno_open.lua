-- ffi/640_ffi_errno_open.lua -- C function failure sets errno.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int open (const char *, int);"

do
  ffi.errno(0)
  local fd = ffi.C.open("/nonexistent/luar-640", 0)
  H.eq(fd, -1, "open fails")
  H.eq(ffi.errno(), 2, "ENOENT visible")
end

do
  H.eq(ffi.errno(7), 2, "setter returns ENOENT")
  H.eq(ffi.errno(), 7, "new errno")
end

do
  ffi.errno(0)
  local fd = ffi.C.open("/nonexistent/luar-640-b", 0)
  H.eq(fd, -1, "second open fails")
  H.eq(ffi.errno(), 2, "second ENOENT")
end

do
  H.eq(ffi.errno(0), 2, "setter after failure")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/640_ffi_errno_open ok")
