-- jit/286_j4_ffi_null_function_arg.lua -- NULL fn pointer passed to C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/286_j4_ffi_null_function_arg: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/286_j4_ffi_null_function_arg: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int helper_is_null_fn (int (*)(int));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local q = ffi.cast("void (*)(void)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)

do H.eq(lib.helper_is_null_fn(p), 1, "NULL fn pointer arg") end
do H.eq(lib.helper_is_null_fn(q), 1, "NULL void fn pointer arg") end
do H.eq(lib.helper_is_null_fn(a), 0, "non-NULL fn pointer arg") end
do H.eq(ffi.callback_error(), nil, "no callback error") end
do H.raises(function () return p(1) end, "NULL function pointer") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/286_j4_ffi_null_function_arg ok")
