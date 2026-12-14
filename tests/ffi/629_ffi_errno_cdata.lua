-- ffi/629_ffi_errno_cdata.lua -- ffi.errno with cdata and nil.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  ffi.errno(ffi.cast("int", 5))
  H.eq(ffi.errno(), 5, "int cdata setter")
end

do
  H.eq(ffi.errno(nil), 5, "nil acts as getter")
end

do
  H.eq(ffi.errno(), 5, "getter repeat")
end

do
  H.raises(function () ffi.errno({}) end, "errno must be a number")
  H.eq(ffi.errno(), 5, "failed table setter preserves errno")
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(ffi.cast("int", 9))
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 9, "cdata errno in callback")
  f:free()
end

print("ffi/629_ffi_errno_cdata ok")
