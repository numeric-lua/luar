-- jit/443_j4_ffi_callback_nonstring_returns_c.lua -- non-string errors by return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/443_j4_ffi_callback_nonstring_returns_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/443_j4_ffi_callback_nonstring_returns_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
void helper_cb_j443 (void (*)(int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local f = ffi.callback("double (int)", function () error({}) end)
  H.eq(f(1), 0, "double returns zero")
  H.eq(ffi.callback_error(), "callback error", "double error fallback")
  f:free()
end

do
  local f = ffi.callback("void * (int)", function () error({}) end)
  H.eq(f(1), nil, "pointer returns nil")
  H.eq(ffi.callback_error(), "callback error", "pointer error fallback")
  f:free()
end

do
  local hits = 0
  local f = ffi.callback("void (int)", function ()
    hits = hits + 1
    error({})
  end)
  H.eq(f(1), nil, "void direct error returns no value")
  H.eq(hits, 1, "void direct receiver ran")
  H.eq(ffi.callback_error(), "callback error", "void direct fallback")
  lib.helper_cb_j443(f)
  H.eq(hits, 2, "void C receiver ran")
  H.eq(ffi.callback_error(), "callback error", "void C fallback")
  f:free()
end

do
  local f = ffi.callback("int (int)", function () return 1 end)
  f:set(function () error(true) end)
  H.eq(f(1), 0, "set receiver error returns zero")
  H.eq(ffi.callback_error(), "callback error", "set receiver fallback")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/443_j4_ffi_callback_nonstring_returns_c ok")
