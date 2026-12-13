-- ffi/591_ffi_callback_recursive.lua -- a callback invoking itself.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local f
f = ffi.callback("int (int)", function (n)
  if n <= 0 then return 0 end
  return 1 + f(n - 1)
end)

do H.eq(f(0), 0, "base case") end
do H.eq(f(5), 5, "recursive result") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (n) return n * 2 end)
  H.eq(g(3), 6, "new callback")
  g:free()
end

print("ffi/591_ffi_callback_recursive ok")
