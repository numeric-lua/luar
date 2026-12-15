-- ffi/637_ffi_errno_after_direct.lua -- setter return after direct packed call.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F637P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F637P", {1, 2})
local f = ffi.callback("int (struct F637P)", function ()
  ffi.errno(5)
  return 1
end)
H.eq(f(p), 1, "direct callback")
f:free()

do
  H.eq(ffi.errno(8), 5, "setter returns callback errno")
  H.eq(ffi.errno(), 8, "new errno")
end

do
  H.eq(ffi.errno(0), 8, "reset returns old")
  H.eq(ffi.errno(), 0, "reset stored")
end

do
  local g = ffi.callback("int (struct F637P)", function ()
    ffi.errno(12)
    return 2
  end)
  H.eq(g(p), 2, "second direct callback")
  H.eq(ffi.errno(3), 12, "second setter returns old")
  g:free()
end

do
  H.eq(ffi.errno(), 3, "final errno")
end

print("ffi/637_ffi_errno_after_direct ok")
