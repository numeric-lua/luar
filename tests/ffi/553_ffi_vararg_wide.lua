-- ffi/553_ffi_vararg_wide.lua -- wide integers and pointers as varargs.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int snprintf (char *, size_t, const char *, ...);"

local buf = ffi.new("char[64]")

do
  local n = ffi.C.snprintf(buf, 64, "%lld", ffi.cast("int64_t", 123))
  H.eq(n, 3, "%lld length")
  H.eq(ffi.string(buf), "123", "%lld text")
end

do
  local n = ffi.C.snprintf(buf, 64, "%llu", ffi.cast("uint64_t", 456))
  H.eq(n, 3, "%llu length")
  H.eq(ffi.string(buf), "456", "%llu text")
end

do
  ffi.C.snprintf(buf, 64, "%p", ffi.cast("void *", 0))
  H.eq(ffi.string(buf), "(nil)", "%p null")
end

do
  local p = ffi.new("int[1]")
  ffi.C.snprintf(buf, 64, "%p", ffi.cast("void *", p))
  H.check(ffi.string(buf):match("^0x") ~= nil, "%p pointer")
end

do
  local n = ffi.C.snprintf(buf, 64, "%d", ffi.cast("int32_t", -7))
  H.eq(n, 2, "int32 length")
  H.eq(ffi.string(buf), "-7", "int32 text")
end

print("ffi/553_ffi_vararg_wide ok")
