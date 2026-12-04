-- ffi/443_ffi_vararg_cache.lua -- alternating vararg signatures on one
-- function must not reuse a stale ffi_cif.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int snprintf(char *buf, size_t size, const char *fmt, ...);
]]

local function call (fmt, ...)
  local b = ffi.new("char[64]")
  ffi.C.snprintf(b, 64, fmt, ...)
  return ffi.string(b)
end

do
  H.eq(call("%d", ffi.cast("int", 7)), "7", "int32 vararg")
  H.eq(call("%s", "abc"), "abc", "pointer vararg")
  H.eq(call("%.1f", 2.5), "2.5", "double vararg")
  H.eq(call("%lld", ffi.cast("long long", 9)), "9", "int64 vararg")
  H.eq(call("%u", ffi.cast("unsigned int", 11)), "11", "uint32 vararg")
end

do
  for i = 1, 12 do
    H.eq(call("%d", ffi.cast("int", i)), tostring(i),
         "int32 repeat " .. i)
    H.eq(call("%s", "x"), "x", "pointer repeat " .. i)
    H.eq(call("%.1f", i + 0.5), tostring(i + 0.5), "double repeat " .. i)
    H.eq(call("%lld", ffi.cast("long long", i * 2)), tostring(i * 2),
         "int64 repeat " .. i)
    H.eq(call("%u", ffi.cast("unsigned int", i * 3)), tostring(i * 3),
         "uint32 repeat " .. i)
  end
end

do
  H.eq(call("%s %d %.1f", "a", ffi.cast("int", 2), 3.5), "a 2 3.5",
       "mixed varargs")
end

print("ffi/443_ffi_vararg_cache ok")
