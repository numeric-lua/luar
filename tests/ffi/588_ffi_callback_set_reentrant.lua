-- ffi/588_ffi_callback_set_reentrant.lua -- set() from inside a callback.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f
f = ffi.callback("int (int)", function (x)
  f:set(function (y) return y * 10 end)
  return x
end)

do
  H.eq(f(1), 1, "old receiver returns")
end

do
  H.eq(f(2), 20, "new receiver after reentrant set")
end

do
  H.eq(f(3), 30, "new receiver repeat")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

print("ffi/588_ffi_callback_set_reentrant ok")
