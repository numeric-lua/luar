-- ffi/652_ffi_errno_fread.lua -- errno across fread on /dev/null.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, [[
void *fopen (const char *, const char *);
size_t fread (void *, size_t, size_t, void *);
int fclose (void *);
]])

local buf = ffi.new("char[8]")
do
  ffi.errno(12)
  local file = ffi.C.fopen("/dev/null", "r")
  H.check(file ~= nil, "fopen succeeds")
  H.eq(ffi.C.fread(buf, 1, 4, file), 0, "fread at EOF")
  H.eq(ffi.C.fclose(file), 0, "fclose succeeds")
  H.eq(ffi.errno(), 12, "errno preserved")
end

do
  H.eq(ffi.errno(13), 12, "setter returns preserved")
  H.eq(ffi.errno(), 13, "new errno")
end

do
  H.eq(ffi.errno(0), 13, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/652_ffi_errno_fread ok")
