-- ffi/589_ffi_callback_free_reentrant.lua -- free() from inside a callback.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f
f = ffi.callback("int (int)", function (x)
  f:free()
  return x
end)

do
  H.eq(f(1), 1, "current invocation completes")
end

do
  H.raises(function () return f(2) end, "already freed")
end

do
  H.raises(function () f:free() end, "already freed")
end

do
  H.raises(function () f:set(function (x) return x end) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

print("ffi/589_ffi_callback_free_reentrant ok")
