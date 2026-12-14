-- ffi/616_ffi_callback_errno_outer.lua -- outer errno and callback errno.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(22)
    return x
  end)
  ffi.errno(11)
  local r = lib.helper_cb_errno(f)
  H.eq(r, 22, "C sees callback errno")
  H.eq(ffi.errno(), 22, "Lua sees callee errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  ffi.errno(11)
  H.eq(lib.helper_cb_errno(f), 0, "C helper resets errno before callback")
  H.eq(ffi.errno(), 0, "Lua sees helper errno")
  f:free()
end

do
  ffi.errno(77)
  local f = ffi.callback("int (int)", function () error("e616") end)
  H.eq(lib.helper_cb_errno(f), 0, "erroring callback does not set errno")
  f:free()
  H.check(ffi.callback_error():find("e616", 1, true) ~= nil, "error report")
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(5)
    return x
  end)
  local cf = ffi.cast("int (*)(int)", f)
  H.eq(lib.helper_cb_errno(cf), 5, "cast callback errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(9)
    return x
  end)
  H.eq(lib.helper_cb_errno(f), 9, "repeated errno")
  f:free()
  H.eq(ffi.errno(), 9, "outer sees final errno")
end

print("ffi/616_ffi_callback_errno_outer ok")
