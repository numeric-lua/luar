-- jit/281_j4_ffi_null_void_function.lua -- NULL void function pointer.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/281_j4_ffi_null_void_function: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/281_j4_ffi_null_void_function: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("void (*)(void)", ffi.NULL)
do H.raises(function () return p() end, "NULL function pointer") end
do H.raises(function () return p(1) end, "NULL function pointer") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-3), 3, "valid function pointer")
end

do
  local ok = pcall(function () return p() end)
  H.eq(ok, false, "repeated NULL call rejected")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/281_j4_ffi_null_void_function ok")
