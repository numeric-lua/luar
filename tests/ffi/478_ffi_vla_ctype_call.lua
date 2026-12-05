-- ffi/478_ffi_vla_ctype_call.lua -- VLA ctype constructors.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local ct = ffi.typeof("int[?]")

do
  local a = ct(3)
  H.eq(ffi.sizeof(a), 3 * ffi.sizeof("int"), "VLA zero size")
  H.eq(a[0], 0, "VLA zero first")
  H.eq(a[2], 0, "VLA zero last")
end

do
  local a = ct(3, {1, 2, 3})
  H.eq(a[0], 1, "VLA init first")
  H.eq(a[1], 2, "VLA init middle")
  H.eq(a[2], 3, "VLA init last")
end

do
  local a = ct(3, {7})
  H.eq(a[0], 7, "VLA broadcast first")
  H.eq(a[1], 7, "VLA broadcast middle")
  H.eq(a[2], 7, "VLA broadcast last")
end

do
  local ok = pcall(function () return ct(-1) end)
  H.eq(ok, false, "VLA negative length rejected")
end

do
  local a = ct(1, {9})
  H.eq(a[0], 9, "VLA one element")
end

print("ffi/478_ffi_vla_ctype_call ok")
