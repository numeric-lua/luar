-- ffi/639_ffi_errno_libc_more.lua -- errno across strlen/malloc/free.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
size_t strlen (const char *);
void *malloc (size_t);
void free (void *);
]]

do
  ffi.errno(11)
  local n = ffi.C.strlen("hello")
  H.eq(n, 5, "strlen result")
  H.eq(ffi.errno(), 11, "strlen preserves errno")
end

do
  ffi.errno(22)
  local p = ffi.C.malloc(16)
  H.check(p ~= nil, "malloc result")
  ffi.C.free(p)
  H.eq(ffi.errno(), 22, "malloc/free preserve errno")
end

do
  H.eq(ffi.errno(33), 22, "setter returns preserved")
  H.eq(ffi.errno(), 33, "new errno")
end

do
  H.eq(ffi.errno(0), 33, "reset returns old")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/639_ffi_errno_libc_more ok")
