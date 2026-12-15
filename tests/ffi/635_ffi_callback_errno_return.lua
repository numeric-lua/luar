-- ffi/635_ffi_callback_errno_return.lua -- old errno visible inside callback.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  ffi.errno(9)
  local seen = 0
  local f = ffi.callback("int (int)", function ()
    seen = ffi.errno(5)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 5, "callback sets new errno")
  H.eq(seen, 0, "callback sees helper-reset errno")
  f:free()
end

do
  H.eq(ffi.errno(8), 5, "main setter returns callback errno")
  H.eq(ffi.errno(), 8, "main stores new errno")
end

do
  local f = ffi.callback("int (int)", function ()
    return ffi.errno(3)
  end)
  H.eq(lib.helper_cb_errno(f), 3, "callback return is old errno")
  f:free()
end

do
  H.eq(ffi.errno(), 3, "errno after callback return")
end

do
  local f = ffi.callback("int (int)", function () return ffi.errno(nil) end)
  H.eq(lib.helper_cb_errno(f), 0, "callback getter sees reset")
  f:free()
end

print("ffi/635_ffi_callback_errno_return ok")
