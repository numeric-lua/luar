-- ffi/624_ffi_packed_direct_errno_set.lua -- set changes callback errno writes.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F624P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F624P", {1, 2})
local f = ffi.callback("int (struct F624P)", function ()
  ffi.errno(88)
  return 1
end)

do
  H.eq(f(p), 1, "first callback")
  H.eq(ffi.errno(), 88, "first errno")
end

do
  f:set(function ()
    ffi.errno(99)
    return 2
  end)
  H.eq(f(p), 2, "updated callback")
  H.eq(ffi.errno(), 99, "updated errno")
end

do
  f:set(function () return 3 end)
  ffi.errno(7)
  H.eq(f(p), 3, "callback without errno")
  H.eq(ffi.errno(), 7, "errno preserved")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local g = ffi.callback("int (struct F624P)", function (v) return v.c end)
  ffi.errno(4)
  H.eq(g(p), 1, "new callback")
  g:free()
end

print("ffi/624_ffi_packed_direct_errno_set ok")
