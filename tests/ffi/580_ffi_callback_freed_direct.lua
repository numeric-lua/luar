-- ffi/580_ffi_callback_freed_direct.lua -- direct calls after cb:free().
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x + 1 end)

do H.eq(f(1), 2, "valid callback") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  H.raises(function () f:free() end, "already freed")
end

do
  H.raises(function () f:set(function (x) return x end) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x * 2 end)
  H.eq(g(3), 6, "new callback after free")
  g:free()
end

print("ffi/580_ffi_callback_freed_direct ok")
