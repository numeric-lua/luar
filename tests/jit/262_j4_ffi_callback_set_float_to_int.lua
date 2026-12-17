-- jit/262_j4_ffi_callback_set_float_to_int.lua -- set receiver float result
-- is converted through an int signature.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/262_j4_ffi_callback_set_float_to_int: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/262_j4_ffi_callback_set_float_to_int: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (int)", function (x) return x end)
do H.eq(f(1), 1, "initial callback") end

do
  f:set(function () return 3.9 end)
  H.eq(f(1), 3, "float truncates through int signature")
end

do
  local s = 0
  for _ = 1, 5 do s = s + f(1) end
  H.eq(s, 15, "loop truncates to int")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("double (int)", function () return 3.9 end)
  H.eq(g(1), 3.9, "double signature preserves fraction")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/262_j4_ffi_callback_set_float_to_int ok")
