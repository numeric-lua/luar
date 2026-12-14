-- ffi/628_ffi_errno_args.lua -- ffi.errno argument conversion.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  ffi.errno(1.9)
  H.eq(ffi.errno(), 1, "float truncates")
end

do
  ffi.errno(-1.9)
  H.eq(ffi.errno(), -1, "negative float truncates")
end

do
  H.raises(function () ffi.errno("x") end, "errno must be a number")
end

do
  local before = ffi.errno()
  H.eq(before, -1, "failed setter leaves errno")
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(1.5)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 1, "callback truncates errno")
  f:free()
end

print("ffi/628_ffi_errno_args ok")
