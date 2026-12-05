-- ffi/463_ffi_c_late_cdef.lua -- a symbol declared after a failed lookup
-- becomes available.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local ok = pcall(function () return ffi.C.atoll end)
  H.eq(ok, false, "atoll missing before cdef")
end

do
  ffi.cdef "long long atoll (const char *);"
  H.eq(tonumber(ffi.C.atoll("3")), 3, "atoll after cdef")
end

do
  ffi.cdef "long long atoll (const char *);"
  H.eq(tonumber(ffi.C.atoll("4")), 4, "atoll after duplicate cdef")
end

do
  local ok = pcall(function () return ffi.C.f463_missing end)
  H.eq(ok, false, "unknown symbol after cdef")
  H.eq(tonumber(ffi.C.atoll("5")), 5, "atoll after unknown symbol")
end

do
  ffi.cdef "long long llabs (long long);"
  H.eq(tonumber(ffi.C.llabs(-6)), 6, "new symbol after failures")
end

print("ffi/463_ffi_c_late_cdef ok")
