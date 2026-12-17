-- jit/263_j4_ffi_callback_set_bad_return.lua -- invalid receiver result
-- becomes zero through an int signature.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/263_j4_ffi_callback_set_bad_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/263_j4_ffi_callback_set_bad_return: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (int)", function (x) return x end)
do H.eq(f(1), 1, "initial callback") end

do
  f:set(function () return "x" end)
  H.eq(f(1), 0, "string receiver result becomes zero")
end

do
  local s = 0
  for _ = 1, 5 do s = s + f(1) end
  H.eq(s, 0, "loop stays zero")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/263_j4_ffi_callback_set_bad_return ok")
