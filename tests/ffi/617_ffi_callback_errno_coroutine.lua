-- ffi/617_ffi_callback_errno_coroutine.lua -- callback errno from a coroutine.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(33)
    return x
  end)
  local co = coroutine.create(function () return lib.helper_cb_errno(f) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 33, "coroutine callback errno")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x)
    ffi.errno(44)
    return x
  end)
  H.eq(lib.helper_cb_errno(f), 44, "main callback errno")
  f:free()
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

print("ffi/617_ffi_callback_errno_coroutine ok")
