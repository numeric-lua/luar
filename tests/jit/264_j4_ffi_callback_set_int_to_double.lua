-- jit/264_j4_ffi_callback_set_int_to_double.lua -- integer receiver result
-- converted through a double signature.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/264_j4_ffi_callback_set_int_to_double: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/264_j4_ffi_callback_set_int_to_double: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("double (int)", function (x) return x + 0.5 end)
do H.eq(f(1), 1.5, "initial double callback") end

do
  f:set(function () return 3 end)
  H.eq(f(1), 3.0, "integer result converted to double")
end

do
  local s = 0.0
  for _ = 1, 2 do s = s + f(1) end
  H.eq(s, 6.0, "loop sums doubles")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("double (int)", function () return 2.5 end)
  H.eq(g(1), 2.5, "new double callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/264_j4_ffi_callback_set_int_to_double ok")
