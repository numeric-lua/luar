-- tests/ffi/402_c_symbol_cache.lua -- repeated ffi.C lookups reuse the cdata.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/402_c_symbol_cache: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
ffi.cdef[[
int abs (int);
size_t strlen (const char *s);
]]

local abs = ffi.C.abs
H.check(rawequal(abs, ffi.C.abs), "repeated lookup must return the same cdata")
H.eq(abs(-7), 7)
local strlen = ffi.C.strlen
H.check(not rawequal(abs, strlen), "different symbols need different cdata")
H.eq(tonumber(strlen("abcd")), 4)
H.check(rawequal(abs, ffi.C.abs), "cache must survive another symbol")

local libc = ffi.load("c")
H.check(rawequal(libc.strlen, libc.strlen), "library namespace cache")
H.eq(tonumber(libc.strlen("abc")), 3)

ffi.cdef[[int atoi (const char *s);]]
H.eq(ffi.C.atoi("42"), 42)
H.check(rawequal(abs, ffi.C.abs), "new declarations keep the symbol cache valid")

print("ffi/402_c_symbol_cache ok")
