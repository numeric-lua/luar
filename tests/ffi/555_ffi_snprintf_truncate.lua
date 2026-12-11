-- ffi/555_ffi_snprintf_truncate.lua -- snprintf truncation semantics.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int snprintf (char *, size_t, const char *, ...);"

do
  local buf = ffi.new("char[8]")
  local n = ffi.C.snprintf(buf, 4, "abcdef")
  H.eq(n, 6, "required length")
  H.eq(ffi.string(buf), "abc", "truncated text")
end

do
  local buf = ffi.new("char[8]", "ZZZ")
  local n = ffi.C.snprintf(buf, 1, "abc")
  H.eq(n, 3, "size-one required length")
  H.eq(ffi.string(buf), "", "size-one NUL")
end

do
  local buf = ffi.new("char[8]")
  local n = ffi.C.snprintf(buf, 8, "abcdefg")
  H.eq(n, 7, "exact length")
  H.eq(ffi.string(buf), "abcdefg", "exact text")
end

do
  local buf = ffi.new("char[8]", "KEEP")
  local n = ffi.C.snprintf(buf, 0, "abc")
  H.eq(n, 3, "zero size length")
  H.eq(ffi.string(buf), "KEEP", "zero size untouched")
end

do
  local buf = ffi.new("char[8]")
  local n = ffi.C.snprintf(buf, 8, "%s", "1234567")
  H.eq(n, 7, "string exact length")
  H.eq(ffi.string(buf), "1234567", "string exact text")
end

print("ffi/555_ffi_snprintf_truncate ok")
