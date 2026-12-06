-- ffi/503_ffi_copy_fill.lua -- ffi.copy and ffi.fill boundaries.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local dst = ffi.new("char[4]")
  local src = ffi.new("char[4]", "abcd")
  ffi.copy(dst, src, 4)
  H.eq(ffi.string(dst, 4), "abcd", "copy cdata")
end

do
  local dst = ffi.new("char[4]")
  ffi.copy(dst, "wxyz", 4)
  H.eq(ffi.string(dst, 4), "wxyz", "copy string")
end

do
  local buf = ffi.new("char[4]", "abcd")
  ffi.fill(buf, 4, 0)
  H.eq(ffi.string(buf, 4), "\0\0\0\0", "fill zero")
end

do
  local buf = ffi.new("char[4]")
  ffi.fill(buf, 4, 65)
  H.eq(ffi.string(buf, 4), "AAAA", "fill A")
end

do
  local buf = ffi.new("char[4]", "abcd")
  ffi.fill(buf, 2, 66)
  H.eq(ffi.string(buf, 4), "BBcd", "fill two bytes")
end

print("ffi/503_ffi_copy_fill ok")
