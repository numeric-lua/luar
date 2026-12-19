-- jit/293_j4_ffi_function_pointer_errno.lua -- errno with fn pointer returns.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/293_j4_ffi_function_pointer_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/293_j4_ffi_function_pointer_errno: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local f = ffi.callback("int (* (int))(int)", function ()
  ffi.errno(33)
  return a
end)

do
  local p = f(1)
  H.eq(p(-4), 4, "returned function pointer callable")
  H.eq(ffi.errno(), 33, "callback errno visible")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (* (int))(int)", function () return a end)
  H.eq(g(1)(-5), 5, "new callback")
  g:free()
end

do
  H.eq(ffi.errno(0), 33, "setter returns old errno")
  H.eq(ffi.errno(), 0, "reset")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/293_j4_ffi_function_pointer_errno ok")
