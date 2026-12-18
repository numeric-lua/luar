-- jit/276_j4_ffi_c_null_function_coroutine.lua -- C NULL fn pointer in coroutine.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/276_j4_ffi_c_null_function_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/276_j4_ffi_c_null_function_coroutine: skipped (FFI unavailable)")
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
do H.check(tostring(p):find("NULL", 1, true) ~= nil, "C returns NULL fnptr") end

local co = coroutine.create(function ()
  local ok, err = pcall(function () return p(1) end)
  return ok, err
end)

local ok, pok, err
do
  ok, pok, err = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(pok, false, "NULL call fails in coroutine")
end

do
  H.check(tostring(err):find("NULL function pointer", 1, true) ~= nil,
          "NULL error message")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-9), 9, "valid function pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/276_j4_ffi_c_null_function_coroutine ok")
