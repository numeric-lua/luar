-- ffi/504_ffi_copy_offsets.lua -- copies with offsets and binary strings.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local dst = ffi.new("char[3]")
  ffi.copy(dst, "a\0b", 3)
  H.eq(dst[0], 97, "binary first")
  H.eq(dst[1], 0, "binary NUL")
  H.eq(dst[2], 98, "binary last")
end

do
  local dst = ffi.new("char[4]", "abcd")
  ffi.copy(dst, "xy", 0)
  H.eq(ffi.string(dst, 4), "abcd", "zero length copy")
end

do
  local dst = ffi.new("char[4]")
  local src = ffi.new("char[4]", "wxyz")
  local p = ffi.cast("char *", src) + 1
  ffi.copy(dst, p, 3)
  H.eq(ffi.string(dst, 3), "xyz", "source offset")
end

do
  local dst = ffi.new("char[6]", "aaaaaa")
  local p = ffi.cast("char *", dst) + 2
  ffi.copy(p, "bc", 2)
  H.eq(ffi.string(dst, 6), "aabcaa", "dest offset")
end

do
  local dst = ffi.new("char[2]")
  local src = ffi.new("char[2]", "hi")
  ffi.copy(dst, src, ffi.sizeof(dst))
  H.eq(ffi.string(dst, 2), "hi", "size-derived length")
end

print("ffi/504_ffi_copy_offsets ok")
