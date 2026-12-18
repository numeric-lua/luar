-- jit/285_j4_ffi_null_function_types.lua -- NULL fn pointers across types.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/285_j4_ffi_null_function_types: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/285_j4_ffi_null_function_types: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local q = ffi.cast("void (*)(void)", 0)

do H.eq(p == q, true, "NULL pointers of different types compare equal") end
do H.eq(p == nil, true, "int fn NULL equals nil") end
do H.eq(q == nil, true, "void fn NULL equals nil") end
do H.raises(function () return p(1) end, "NULL function pointer") end
do H.raises(function () return q() end, "NULL function pointer") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/285_j4_ffi_null_function_types ok")
