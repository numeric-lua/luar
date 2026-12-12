-- ffi/586_ffi_callback_set_release.lua -- set() releases the old receiver.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local finalized = 0
local f = ffi.callback("int (int)", function (x) return x end)

do
  local holder = ffi.gc(ffi.new("int[1]"), function () finalized = finalized + 1 end)
  f:set(function (x) return x + holder[0] end)
  H.eq(f(1), 1, "old receiver call")
end

do
  f:set(function (x) return x * 2 end)
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(finalized, 1, "old closure released")
  H.eq(f(3), 6, "new receiver")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x end)
  H.eq(g(2), 2, "new callback")
  g:free()
end

do
  collectgarbage("collect")
  H.eq(finalized, 1, "finalizer once")
end

print("ffi/586_ffi_callback_set_release ok")
