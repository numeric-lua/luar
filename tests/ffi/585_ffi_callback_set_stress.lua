-- ffi/585_ffi_callback_set_stress.lua -- repeated receiver replacement.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x end)

do
  for i = 1, 1000 do
    f:set(function (x) return x + i end)
  end
  H.eq(f(0), 1000, "last receiver")
end

do
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(f(1), 1001, "receiver after GC")
end

do
  f:set(function (x) return x end)
  H.eq(f(5), 5, "reset receiver")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x * 2 end)
  H.eq(g(3), 6, "new callback")
  g:free()
end

print("ffi/585_ffi_callback_set_stress ok")
