-- ffi/481_ffi_vla_incomplete.lua -- incomplete VLA layout queries.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local ok = pcall(ffi.sizeof, "int[?]")
  H.eq(ok, false, "VLA sizeof without length rejected")
end

do
  H.eq(ffi.alignof("int[?]"), ffi.alignof("int"), "VLA align without length")
end

do
  H.eq(ffi.sizeof("int[?]", 3), 12, "VLA size with length")
end

do
  H.eq(ffi.sizeof("int[?]", 0), 0, "VLA zero length")
end

do
  local ok = pcall(ffi.sizeof, "int[?]", -2)
  H.eq(ok, false, "VLA negative length")
end

print("ffi/481_ffi_vla_incomplete ok")
