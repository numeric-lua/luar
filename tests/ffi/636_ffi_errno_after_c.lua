-- ffi/636_ffi_errno_after_c.lua -- setter return after a C call sets errno.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

local f = ffi.callback("int (int)", function ()
  ffi.errno(5)
  return 1
end)
H.eq(lib.helper_cb_errno(f), 5, "C sees callback errno")
f:free()

do
  H.eq(ffi.errno(8), 5, "setter returns C-visible errno")
  H.eq(ffi.errno(), 8, "new errno")
end

do
  H.eq(ffi.errno(0), 8, "reset returns old")
  H.eq(ffi.errno(), 0, "reset value")
end

do
  local g = ffi.callback("int (int)", function ()
    ffi.errno(12)
    return 1
  end)
  H.eq(lib.helper_cb_errno(g), 12, "second C errno")
  g:free()
end

do
  H.eq(ffi.errno(3), 12, "second setter returns old")
  H.eq(ffi.errno(), 3, "second new value")
end

print("ffi/636_ffi_errno_after_c ok")
