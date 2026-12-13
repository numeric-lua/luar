-- ffi/592_ffi_packed_callback_recursive.lua -- recursive direct packed callback.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F592P { char c; int i; } __attribute__((packed));
]]

ffi.callback_error()
local p = ffi.new("struct F592P", {1, 2})
local f
f = ffi.callback("int (struct F592P, int)", function (v, n)
  if n <= 0 then return v.c end
  return 1 + f(v, n - 1)
end)

do H.eq(f(p, 0), 1, "packed base case") end
do H.eq(f(p, 5), 6, "packed recursion") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct F592P, int)",
                         function (v, n) return v.i + n end)
  H.eq(g(p, 3), 5, "new packed callback")
  g:free()
end

print("ffi/592_ffi_packed_callback_recursive ok")
