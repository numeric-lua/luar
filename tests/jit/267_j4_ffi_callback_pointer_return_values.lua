-- jit/267_j4_ffi_callback_pointer_return_values.lua -- pointer callback returns.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/267_j4_ffi_callback_pointer_return_values: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/267_j4_ffi_callback_pointer_return_values: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local f = ffi.callback("const char * (int)", function ()
  return ffi.cast("const char *", s)
end)
do H.eq(ffi.string(f(1)), "abc", "cdata string pointer") end

do
  f:set(function () return "x" end)
  H.eq(f(1), nil, "Lua string becomes NULL")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("const char * (int)",
                         function () return ffi.cast("const char *", s) end)
  H.eq(ffi.string(g(1)), "abc", "new pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/267_j4_ffi_callback_pointer_return_values ok")
