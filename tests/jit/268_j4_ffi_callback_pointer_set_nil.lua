-- jit/268_j4_ffi_callback_pointer_set_nil.lua -- nil clears a pointer callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/268_j4_ffi_callback_pointer_set_nil: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/268_j4_ffi_callback_pointer_set_nil: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local f = ffi.callback("const char * (int)",
                       function () return ffi.cast("const char *", s) end)
do H.eq(ffi.string(f(1)), "abc", "initial pointer") end

do
  f:set(function () return nil end)
  H.eq(f(1), nil, "nil receiver result")
end

do
  local c = 0
  for _ = 1, 5 do if f(1) == nil then c = c + 1 end end
  H.eq(c, 5, "loop sees NULL")
end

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
print("jit/268_j4_ffi_callback_pointer_set_nil ok")
