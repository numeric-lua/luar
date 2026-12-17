-- jit/265_j4_ffi_callback_set_int_to_bool.lua -- integer receiver result
-- converted through a bool signature.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/265_j4_ffi_callback_set_int_to_bool: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/265_j4_ffi_callback_set_int_to_bool: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("_Bool (int)", function () return false end)
do H.eq(f(1), false, "initial bool callback") end

do
  f:set(function () return 1 end)
  H.eq(f(1), true, "integer 1 becomes true")
end

do
  local c = 0
  for _ = 1, 5 do if f(1) then c = c + 1 end end
  H.eq(c, 5, "loop sees true")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("_Bool (int)", function () return false end)
  H.eq(g(1), false, "new bool callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/265_j4_ffi_callback_set_int_to_bool ok")
