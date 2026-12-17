-- jit/261_j4_ffi_callback_set_return_type.lua -- set keeps the original
-- callback return type when converting the receiver result.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/261_j4_ffi_callback_set_return_type: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/261_j4_ffi_callback_set_return_type: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (int)", function (x) return x end)
do H.eq(f(1), 1, "initial int callback") end

do
  f:set(function () return ffi.cast("unsigned int", -1) end)
  H.eq(f(1), -1, "unsigned result converted through int signature")
end

do
  local s = 0
  for _ = 1, 5 do s = s + f(1) end
  H.eq(s, -5, "loop uses int conversion")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("unsigned int (int)",
                         function () return ffi.cast("unsigned int", -1) end)
  H.eq(g(1), 4294967295, "unsigned signature preserves value")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/261_j4_ffi_callback_set_return_type ok")
