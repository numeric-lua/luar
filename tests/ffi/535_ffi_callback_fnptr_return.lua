-- ffi/535_ffi_callback_fnptr_return.lua -- callbacks returning function/pointer.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local inner = ffi.cast("int (*)(int)", function (x) return x * 2 end)
  local outer = ffi.cast("int (*(*)(void))(int)", function () return inner end)
  H.eq(outer()(3), 6, "function pointer return")
end

do
  local inner = ffi.cast("int (*)(int)", function (x) return x + 5 end)
  local outer = ffi.cast("int (*(*)(void))(int)", function () return inner end)
  H.eq(outer()(10), 15, "returned function call")
end

do
  local arr = ffi.new("int[2]", {7, 8})
  local f = ffi.cast("int *(*)(void)", function () return arr end)
  H.eq(f()[1], 8, "pointer return array")
end

do
  local f = ffi.cast("void *(*)(void)", function () return nil end)
  H.eq(f(), nil, "null pointer return")
end

do
  local arr = ffi.new("int[1]", {9})
  local f = ffi.cast("int *(*)(void)", function () return arr end)
  H.eq(f()[0], 9, "repeat pointer return")
end

print("ffi/535_ffi_callback_fnptr_return ok")
