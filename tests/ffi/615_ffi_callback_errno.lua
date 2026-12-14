-- ffi/615_ffi_callback_errno.lua -- errno set by a Lua callback is visible
-- to the surrounding C function.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(123)
    return x
  end)
  H.eq(lib.helper_cb_errno(f), 123, "errno set by callback")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(45)
    return x + 1
  end)
  H.eq(lib.helper_cb_errno(f), 45, "second errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(0)
    return x
  end)
  H.eq(lib.helper_cb_errno(f), 0, "zero errno")
  f:free()
end

do
  ffi.errno(99)
  local f = ffi.callback("int (int)", function () error("err615") end)
  H.eq(lib.helper_cb_errno(f), 0, "erroring callback leaves errno untouched")
  f:free()
  H.check(ffi.callback_error():find("err615", 1, true) ~= nil, "error report")
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(7)
    return x
  end)
  local cf = ffi.cast("int (*)(int)", f)
  H.eq(lib.helper_cb_errno(f), 7, "errno through cast")
  f:free()
  H.eq(cf(1), 0, "tombstone after errno test")
end

print("ffi/615_ffi_callback_errno ok")
