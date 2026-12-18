-- jit/282_j4_ffi_null_function_equality.lua -- NULL fn pointer equality rules.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/282_j4_ffi_null_function_equality: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/282_j4_ffi_null_function_equality: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
do H.eq(p == nil, true, "NULL function pointer equals nil") end
do H.eq(p == ffi.NULL, true, "NULL function pointer equals ffi.NULL") end
do H.eq(p ~= nil, false, "not unequal to nil") end
do H.eq(type(p), "cdata", "still a cdata") end
do H.raises(function () return p(1) end, "NULL function pointer") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/282_j4_ffi_null_function_equality ok")
