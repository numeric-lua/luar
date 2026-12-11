-- ffi/554_ffi_vararg_width.lua -- dynamic width/precision and %n.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int snprintf (char *, size_t, const char *, ...);"

local buf = ffi.new("char[64]")

do
  local n = ffi.C.snprintf(buf, 64, "%*d",
                           ffi.cast("int", 5), ffi.cast("int", 7))
  H.eq(n, 5, "width length")
  H.eq(ffi.string(buf), "    7", "width text")
end

do
  local n = ffi.C.snprintf(buf, 64, "%.*f",
                           ffi.cast("int", 2), 1.5)
  H.eq(n, 4, "precision length")
  H.eq(ffi.string(buf), "1.50", "precision text")
end

do
  local n = ffi.C.snprintf(buf, 64, "%-*d",
                           ffi.cast("int", 5), ffi.cast("int", 7))
  H.eq(n, 5, "left width length")
  H.eq(ffi.string(buf), "7    ", "left width text")
end

do
  local count = ffi.new("int[1]")
  local n = ffi.C.snprintf(buf, 64, "abc%n", count)
  H.eq(n, 3, "%n length")
  H.eq(count[0], 3, "%n count")
end

do
  local n = ffi.C.snprintf(buf, 64, "%*.*f",
                           ffi.cast("int", 6), ffi.cast("int", 1), 2.25)
  H.eq(n, 6, "width+precision length")
  H.eq(ffi.string(buf), "   2.2", "width+precision text")
end

print("ffi/554_ffi_vararg_width ok")
