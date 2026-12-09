-- ffi/524_ffi_memory_funcs.lua -- libc memory helpers through FFI.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void *memcpy (void *, const void *, size_t);
void *memmove (void *, const void *, size_t);
void *memset (void *, int, size_t);
int memcmp (const void *, const void *, size_t);
]]

do
  local a = ffi.new("char[4]", "abcd")
  local b = ffi.new("char[4]")
  ffi.C.memcpy(b, a, 4)
  H.eq(ffi.string(b, 4), "abcd", "memcpy")
end

do
  local b = ffi.new("char[4]", "abcd")
  ffi.C.memset(b, 65, 2)
  H.eq(ffi.string(b, 4), "AAcd", "memset partial")
end

do
  local a = ffi.new("char[4]", "abcd")
  local b = ffi.new("char[4]", "abcd")
  local c = ffi.new("char[4]", "abce")
  H.eq(ffi.C.memcmp(a, b, 4), 0, "memcmp equal")
  H.check(ffi.C.memcmp(a, c, 4) ~= 0, "memcmp different")
end

do
  local buf = ffi.new("char[7]", "abcdef")
  ffi.C.memmove(ffi.cast("char *", buf) + 1, buf, 5)
  H.eq(ffi.string(buf, 6), "aabcde", "memmove overlap")
end

do
  local b = ffi.new("char[4]", "abcd")
  ffi.C.memset(b, 0, 4)
  H.eq(ffi.string(b, 4), "\0\0\0\0", "memset zero")
end

print("ffi/524_ffi_memory_funcs ok")
