-- ffi/581_ffi_callback_freed_gc.lua -- freeing then collecting a callback.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x end)

do
  H.eq(f(2), 2, "callback before free")
  f:free()
end

do
  collectgarbage("collect")
  collectgarbage("collect")
  H.raises(function () return f(1) end, "already freed")
end

do
  H.raises(function () f:free() end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

do
  H.eq(type(f), "cdata", "freed cdata retained")
end

print("ffi/581_ffi_callback_freed_gc ok")
