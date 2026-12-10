-- ffi/551_ffi_vararg_ctype.lua -- vararg ctype identity and calls.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
int snprintf (char *buf, size_t n, const char *fmt, ...);
]]

local sig = "int (char *, size_t, const char *, ...)"
local ct = ffi.typeof(ffi.C.snprintf)

do H.eq(ct == ffi.typeof(sig), true, "vararg ctype identity") end
do H.eq(ffi.istype(sig, ffi.C.snprintf), true, "vararg istype") end

do
  local buf = ffi.new("char[16]")
  H.eq(ffi.C.snprintf(buf, 16, "plain"), 5, "no varargs")
  H.eq(ffi.string(buf), "plain", "no varargs text")
end

do
  local buf = ffi.new("char[16]")
  local n = ffi.C.snprintf(buf, 16, "%d", ffi.cast("int", 42))
  H.eq(n, 2, "int vararg length")
  H.eq(ffi.string(buf), "42", "int vararg text")
end

do
  local buf = ffi.new("char[32]")
  local n = ffi.C.snprintf(buf, 32, "%s:%d", "x", ffi.cast("int", 7))
  H.eq(n, 3, "mixed vararg length")
  H.eq(ffi.string(buf), "x:7", "mixed vararg text")
end

print("ffi/551_ffi_vararg_ctype ok")
