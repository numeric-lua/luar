-- ffi/627_ffi_callback_errno_trunc.lua -- errno is a C int.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(4294967301)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 5, "32-bit truncation")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(4294967296 + 7)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 7, "wrap plus")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(2147483647)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), 2147483647, "int max")
  f:free()
end

do
  local f = ffi.callback("int (int)", function ()
    ffi.errno(2147483648)
    return 1
  end)
  H.eq(lib.helper_cb_errno(f), -2147483648, "int min wrap")
  f:free()
end

do
  local f = ffi.callback("int (int)", function () return 1 end)
  H.eq(lib.helper_cb_errno(f), 0, "reset errno")
  f:free()
end

print("ffi/627_ffi_callback_errno_trunc ok")
