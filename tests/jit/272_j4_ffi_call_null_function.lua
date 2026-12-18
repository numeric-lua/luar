-- jit/272_j4_ffi_call_null_function.lua -- calling a NULL function pointer.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/272_j4_ffi_call_null_function: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/272_j4_ffi_call_null_function: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (* (int))(int)", function () return nil end)
local p = f(1)

do
  H.check(tostring(p):find("NULL", 1, true) ~= nil, "NULL function pointer cdata")
end

do
  H.raises(function () return p(1) end, "NULL function pointer")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-9), 9, "valid function pointer still works")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/272_j4_ffi_call_null_function ok")
