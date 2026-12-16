-- ffi/654_ffi_errno_fflush.lua -- ENOSPC on fflush of /dev/full.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, [[
void *fopen (const char *, const char *);
size_t fwrite (const void *, size_t, size_t, void *);
int fflush (void *);
int fclose (void *);
]])

local buf = ffi.new("char[4]", "abcd")
local file = ffi.C.fopen("/dev/full", "w")
H.check(file ~= nil, "fopen /dev/full")

ffi.errno(0)
H.eq(ffi.C.fwrite(buf, 1, 4, file), 4, "buffered fwrite")

do
  H.eq(ffi.C.fflush(file), -1, "fflush fails")
  H.eq(ffi.errno(), 28, "ENOSPC visible")
end

do
  H.eq(ffi.C.fclose(file), 0, "fclose after failed flush")
  H.eq(ffi.errno(), 28, "errno retained")
end

do
  H.eq(ffi.errno(0), 28, "setter returns ENOSPC")
  H.eq(ffi.errno(), 0, "reset")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/654_ffi_errno_fflush ok")
