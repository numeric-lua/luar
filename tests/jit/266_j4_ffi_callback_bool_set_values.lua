-- jit/266_j4_ffi_callback_bool_set_values.lua -- bool receiver result rules.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/266_j4_ffi_callback_bool_set_values: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/266_j4_ffi_callback_bool_set_values: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("_Bool (int)", function () return false end)
do H.eq(f(1), false, "initial bool callback") end

do
  f:set(function () return "x" end)
  H.eq(f(1), false, "string becomes false")
end

do
  f:set(function () return 0 end)
  H.eq(f(1), false, "zero becomes false")
end

do
  f:set(function () return 2 end)
  H.eq(f(1), true, "nonzero becomes true")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
  local g = ffi.callback("_Bool (int)", function () return false end)
  H.eq(g(1), false, "new bool callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/266_j4_ffi_callback_bool_set_values ok")
