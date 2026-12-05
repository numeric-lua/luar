-- ffi/480_ffi_vla_layout.lua -- sizeof/alignof for VLA types.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  H.eq(ffi.sizeof("int[?]", 3), 3 * ffi.sizeof("int"), "VLA size 3")
end

do
  H.eq(ffi.sizeof("int[?]", 0), 0, "VLA size 0")
end

do
  H.eq(ffi.alignof("int[?]", 3), ffi.alignof("int"), "VLA alignment")
end

do
  local ok = pcall(ffi.sizeof, "int[?]", -1)
  H.eq(ok, false, "VLA negative size rejected")
end

do
  local ct = ffi.typeof("int[?]")
  local a = ct(4)
  H.eq(ffi.sizeof(a), 4 * ffi.sizeof("int"), "VLA cdata size")
end

print("ffi/480_ffi_vla_layout ok")
