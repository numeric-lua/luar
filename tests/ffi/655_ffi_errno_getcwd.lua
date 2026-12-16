-- ffi/655_ffi_errno_getcwd.lua -- ERANGE from a too-small getcwd buffer.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "char *getcwd (char *, size_t);")
local small = ffi.new("char[1]")

do
  ffi.errno(0)
  local r = ffi.C.getcwd(small, 1)
  H.eq(r, nil, "small buffer fails")
  H.eq(ffi.errno(), 34, "ERANGE visible")
end

do
  local big = ffi.new("char[4096]")
  ffi.errno(0)
  local r = ffi.C.getcwd(big, 4096)
  H.check(r ~= nil, "large buffer succeeds")
  H.eq(ffi.errno(), 0, "errno clean after success")
end

do
  H.eq(ffi.errno(7), 0, "setter returns clean errno")
  H.eq(ffi.errno(), 7, "new errno")
end

do
  H.eq(ffi.errno(0), 7, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/655_ffi_errno_getcwd ok")
