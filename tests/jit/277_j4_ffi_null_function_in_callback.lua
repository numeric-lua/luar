-- jit/277_j4_ffi_null_function_in_callback.lua -- NULL call inside callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/277_j4_ffi_null_function_in_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/277_j4_ffi_null_function_in_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int (*helper_null_fn (void)) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = lib.helper_null_fn()
local f = ffi.callback("int (int)", function ()
  return p(1)
end)

do H.eq(f(1), 0, "NULL call inside callback becomes zero") end

do
  H.check(ffi.callback_error():find("NULL function pointer", 1, true) ~= nil,
          "NULL error reported")
end

do H.eq(ffi.callback_error(), nil, "error consumed") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-3), 3, "valid function pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/277_j4_ffi_null_function_in_callback ok")
