-- ffi/525_ffi_string_funcs.lua -- libc string helpers through FFI.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
int strcmp (const char *, const char *);
int strncmp (const char *, const char *, size_t);
char *strchr (const char *, int);
char *strrchr (const char *, int);
size_t strlen (const char *);
]]

do
  H.eq(ffi.C.strcmp("abc", "abc"), 0, "strcmp equal")
  H.check(ffi.C.strcmp("abc", "abd") < 0, "strcmp order")
end

do
  H.eq(ffi.C.strncmp("abc", "abd", 2), 0, "strncmp prefix")
  H.check(ffi.C.strncmp("abc", "abd", 3) < 0, "strncmp full")
end

do
  local p = ffi.C.strchr("hello", string.byte("l"))
  H.eq(ffi.string(p), "llo", "strchr first")
end

do
  local p = ffi.C.strrchr("hello", string.byte("l"))
  H.eq(ffi.string(p), "lo", "strrchr last")
end

do
  H.eq(ffi.C.strlen("hello"), 5, "strlen")
  H.eq(ffi.C.strchr("hello", string.byte("z")), nil, "strchr missing")
end

print("ffi/525_ffi_string_funcs ok")
