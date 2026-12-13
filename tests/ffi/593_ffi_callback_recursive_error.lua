-- ffi/593_ffi_callback_recursive_error.lua -- error unwinds nested invocations.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local f
f = ffi.callback("int (int)", function (n)
  if n == 0 then error("rec593") end
  return f(n - 1)
end)

do H.eq(f(2), 0, "nested error result") end

do
  H.check(ffi.callback_error():find("rec593", 1, true) ~= nil, "error report")
end

do
  f:set(function (n) return n + 1 end)
  H.eq(f(2), 3, "callback usable after unwind")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (n) return n * 2 end)
  H.eq(g(3), 6, "new callback")
  g:free()
end

print("ffi/593_ffi_callback_recursive_error ok")
