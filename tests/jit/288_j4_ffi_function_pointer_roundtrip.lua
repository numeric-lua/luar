-- jit/288_j4_ffi_function_pointer_roundtrip.lua -- C round-trips fn pointers.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/288_j4_ffi_function_pointer_roundtrip: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/288_j4_ffi_function_pointer_roundtrip: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)

do H.eq(lib.helper_id_fn(p), nil, "NULL round-trip") end
do H.eq(lib.helper_id_fn(a)(-5), 5, "live round-trip") end
do H.eq(ffi.callback_error(), nil, "no callback error") end
do H.raises(function () return lib.helper_id_fn(p)(1) end,
           "NULL function pointer") end
do H.eq(a(-6), 6, "original pointer still callable") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/288_j4_ffi_function_pointer_roundtrip ok")
