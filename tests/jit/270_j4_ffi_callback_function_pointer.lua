-- jit/270_j4_ffi_callback_function_pointer.lua -- function-pointer returns.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/270_j4_ffi_callback_function_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/270_j4_ffi_callback_function_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", ffi.C.abs)
local f = ffi.callback("int (* (int))(int)", function () return p end)
do H.eq(f(1)(-3), 3, "initial function pointer") end

do
  f:set(function () return nil end)
  H.eq(f(1), nil, "nil function pointer")
end

do
  f:set(function () return p end)
  H.eq(f(1)(-4), 4, "updated function pointer")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (* (int))(int)", function () return p end)
  H.eq(g(1)(-5), 5, "new function pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/270_j4_ffi_callback_function_pointer ok")
