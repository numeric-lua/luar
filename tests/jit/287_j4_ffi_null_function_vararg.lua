-- jit/287_j4_ffi_null_function_vararg.lua -- NULL fn pointer vararg.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/287_j4_ffi_null_function_vararg: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/287_j4_ffi_null_function_vararg: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int helper_is_null_fn_vararg (int, ...);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)

do H.eq(lib.helper_is_null_fn_vararg(1, p), 1, "NULL fn vararg") end
do H.eq(lib.helper_is_null_fn_vararg(1, a), 0, "non-NULL fn vararg") end
do H.eq(ffi.callback_error(), nil, "no callback error") end
do H.raises(function () return p(1) end, "NULL function pointer") end
do H.eq(a(-7), 7, "valid function pointer") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/287_j4_ffi_null_function_vararg ok")
