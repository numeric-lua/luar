-- jit/283_j4_ffi_null_function_tostring.lua -- NULL function pointer tostring.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/283_j4_ffi_null_function_tostring: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/283_j4_ffi_null_function_tostring: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local s = tostring(p)
do H.check(s:find("NULL", 1, true) ~= nil, "tostring shows NULL") end
do H.eq(tostring(p), s, "tostring stable") end
do H.eq(p == p, true, "self equality") end
do H.raises(function () return p(1) end, "NULL function pointer") end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-1), 1, "non-NULL tostring still callable")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/283_j4_ffi_null_function_tostring ok")
