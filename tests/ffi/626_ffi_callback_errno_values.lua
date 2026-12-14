-- ffi/626_ffi_callback_errno_values.lua -- errno value range in callbacks.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(-1)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), -1, "negative errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(0)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 0, "zero errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(255)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 255, "positive errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(1000)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 1000, "large errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(lib.helper_cb_errno(f), 0, "callback without errno write")
  f:free()
end

print("ffi/626_ffi_callback_errno_values ok")
