-- jit/284_j4_ffi_null_function_compare.lua -- NULL vs non-NULL fn pointers.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/284_j4_ffi_null_function_compare: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/284_j4_ffi_null_function_compare: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local q = ffi.cast("int (*)(int)", ffi.C.abs)

do H.eq(p == q, false, "NULL unequal to abs") end
do H.eq(p ~= q, true, "NULL ~= abs") end
do H.eq(q == q, true, "abs self-equal") end
do H.eq(q(-5), 5, "abs callable") end
do H.raises(function () return p(1) end, "NULL function pointer") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/284_j4_ffi_null_function_compare ok")
