-- ffi/343_array_fill_empty.lua -- zero-length fills must not touch the
-- destination or require a non-NULL pointer.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local p = ffi.cast("int *", 0)

do
  H.eq(ffi.array_fill(p, {}, 0), p, "table empty NULL")
end

do
  local cp = ffi.cast("char *", 0)
  H.eq(ffi.array_fill(cp, "", 0), cp, "string empty NULL")
  H.eq(ffi.array_fill(cp, "abc", 0), cp, "string zero count NULL")
end

do
  local src = ffi.new("int[0]")
  H.eq(ffi.array_fill(p, src, 0), p, "cdata empty NULL")
  local src2 = ffi.new("int[2]", {1, 2})
  H.eq(ffi.array_fill(p, src2, 0), p, "cdata zero count NULL")
  H.eq(ffi.array_fill(p, ffi.new("float[1]"), 0), p,
       "incompatible cdata zero count NULL")
end

do
  H.eq(ffi.array_fill(p, 7, 0), p, "scalar empty NULL")
  H.eq(ffi.array_fill(p, true, 0), p, "boolean empty NULL")
end

do
  local a = ffi.new("int[2]", {9, 9})
  ffi.array_fill(a, {1, 2}, 0, 2)
  H.eq(a[0], 9, "empty table offset start")
  H.eq(a[1], 9, "empty table offset tail")
  ffi.array_fill(a, "x", 0, 2)
  H.eq(a[1], 9, "empty string other type")
end

print("ffi/343_array_fill_empty ok")
