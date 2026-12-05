-- ffi/479_ffi_vla_ctype_errors.lua -- VLA initializer boundaries.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local ct = ffi.typeof("int[?]")

do
  local a = ct(3, {1, 2})
  H.eq(a[0], 1, "short init first")
  H.eq(a[1], 2, "short init second")
  H.eq(a[2], 0, "short init zero tail")
end

do
  H.raises(function () ct(3, {1, 2, 3, 4}) end, "initializer too long")
end

do
  local a = ct(0, {})
  H.eq(ffi.sizeof(a), 0, "zero-length VLA")
end

do
  H.raises(function () ct(3, "abc") end, "cannot initialize")
end

do
  local a = ct(2, {ffi.new("int", 5), ffi.new("int", 6)})
  H.eq(a[0], 5, "cdata initializer first")
  H.eq(a[1], 6, "cdata initializer second")
end

print("ffi/479_ffi_vla_ctype_errors ok")
