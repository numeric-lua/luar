-- ffi/650_ffi_errno_fopen.lua -- ENOENT from failed fopen.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "void *fopen (const char *, const char *);")

do
  ffi.errno(0)
  local f = ffi.C.fopen("/nonexistent/luar-650", "r")
  H.eq(f, nil, "fopen fails")
  H.eq(ffi.errno(), 2, "ENOENT visible")
end

do
  H.eq(ffi.errno(8), 2, "setter returns ENOENT")
  H.eq(ffi.errno(), 8, "new errno")
end

do
  H.eq(ffi.errno(0), 8, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local cb = ffi.callback("int (int)", function (x) return x end)
  H.eq(cb(1), 1, "new callback")
  cb:free()
end

print("ffi/650_ffi_errno_fopen ok")
