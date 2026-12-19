-- jit/290_j4_ffi_function_pointer_coroutine.lua -- fn pointer callbacks in co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/290_j4_ffi_function_pointer_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/290_j4_ffi_function_pointer_coroutine: skipped (FFI unavailable)")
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
local f = ffi.callback("int (* (int))(int)",
                       function () return lib.helper_id_fn(a) end)

do
  local co = coroutine.create(function () return f(1)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "fn pointer callback in coroutine")
end

do
  f:set(function () return lib.helper_id_fn(p) end)
  local co = coroutine.wrap(function () return f(1) end)
  H.eq(co(), nil, "NULL in coroutine")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (* (int))(int)",
                         function () return lib.helper_id_fn(a) end)
  H.eq(g(1)(-4), 4, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/290_j4_ffi_function_pointer_coroutine ok")
