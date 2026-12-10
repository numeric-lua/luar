-- ffi/552_ffi_vararg_promotions.lua -- default argument promotions.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int snprintf (char *, size_t, const char *, ...);"

local buf = ffi.new("char[64]")

do
  H.eq(ffi.C.snprintf(buf, 64, "%f", 1.5), 8, "number float length")
  H.eq(ffi.string(buf), "1.500000", "number float text")
end

do
  H.eq(ffi.C.snprintf(buf, 64, "%e", 1.5), 12, "number exponent length")
  H.eq(ffi.string(buf), "1.500000e+00", "number exponent text")
end

do
  local d = ffi.new("double", 2.5)
  H.eq(ffi.C.snprintf(buf, 64, "%f", d), 8, "cdata double length")
  H.eq(ffi.string(buf), "2.500000", "cdata double text")
end

do
  H.eq(ffi.C.snprintf(buf, 64, "%d", true), 1, "bool promoted length")
  H.eq(ffi.string(buf), "1", "bool promoted text")
end

do
  H.eq(ffi.C.snprintf(buf, 64, "%s", "ok"), 2, "string length")
  H.eq(ffi.string(buf), "ok", "string text")
end

print("ffi/552_ffi_vararg_promotions ok")
