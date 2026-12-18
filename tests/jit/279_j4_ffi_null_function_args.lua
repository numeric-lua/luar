-- jit/279_j4_ffi_null_function_args.lua -- NULL guard runs before arity check.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/279_j4_ffi_null_function_args: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/279_j4_ffi_null_function_args: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
do H.raises(function () return p() end, "NULL function pointer") end
do H.raises(function () return p(1, 2) end, "NULL function pointer") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.raises(function () return q() end, "wrong number of arguments")
  H.eq(q(-2), 2, "valid function pointer")
end

do
  local ok = pcall(function () return p(1) end)
  H.eq(ok, false, "NULL still rejected")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/279_j4_ffi_null_function_args ok")
