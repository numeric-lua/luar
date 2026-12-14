-- ffi/622_ffi_callback_nested_errno.lua -- errno from a nested callback.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_cb_errno (int (*)(int));"

ffi.callback_error()
local inner = ffi.callback("int (int)", function (x)
  ffi.errno(22)
  return x
end)
local outer = ffi.callback("int (int)", function (x)
  return lib.helper_cb_errno(inner) + x
end)

do H.eq(lib.helper_cb_errno(outer), 22, "nested callback sets outer errno") end

do H.eq(outer(1), 23, "outer return includes inner value") end

do
  local bad = ffi.callback("int (int)", function () error("e622") end)
  local wrap = ffi.callback("int (int)", function (x)
    lib.helper_cb_errno(bad)
    ffi.errno(31)
    return x
  end)
  H.eq(lib.helper_cb_errno(wrap), 31, "outer overwrites inner error errno")
  H.check(ffi.callback_error():find("e622", 1, true) ~= nil, "inner error report")
end

do
  outer:free()
  inner:free()
  H.eq(type(outer), "cdata", "freed callbacks retained")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

print("ffi/622_ffi_callback_nested_errno ok")
