-- ffi/589_ffi_callback_free_reentrant.lua -- free() from inside a callback
-- is rejected while the invocation is active.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f
f = ffi.callback("int (int)", function (x)
  f:free()
  return x
end)

do
  H.eq(f(1), 0, "reentrant free rejected")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                   1, true) ~= nil, "error message")
end

do
  f:set(function (x) return x end)
  H.eq(f(2), 2, "callback remains usable")
end

do
  f:free()
  H.raises(function () return f(3) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

print("ffi/589_ffi_callback_free_reentrant ok")
