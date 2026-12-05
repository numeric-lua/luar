-- ffi/462_ffi_c_symbol_cache.lua -- symbol cache survives eviction.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
int abs(int);
long labs(long);
size_t strlen(const char *);
int atoi(const char *);
long atol(const char *);
]]

do H.eq(ffi.C.abs(-3), 3, "abs cached") end
do H.eq(ffi.C.labs(-4), 4, "labs cached") end
do H.eq(ffi.C.strlen("abc"), 3, "strlen cached") end
do H.eq(ffi.C.atoi("12"), 12, "atoi cached") end
do H.eq(ffi.C.atol("13"), 13, "atol cached") end

do
  for i = 1, 20 do
    H.eq(ffi.C.abs(-i), i, "abs after eviction " .. i)
    H.eq(ffi.C.strlen("abcd"), 4, "strlen after eviction " .. i)
  end
end

print("ffi/462_ffi_c_symbol_cache ok")
