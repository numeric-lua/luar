-- jit/248_j4_ffi_callback_pointer_set_loop.lua -- pointer callback swap in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/248_j4_ffi_callback_pointer_set_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/248_j4_ffi_callback_pointer_set_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.new("int[1]", {1})
local b = ffi.new("int[1]", {2})
local f
f = ffi.callback("int * (int)", function ()
  f:set(function () return b end)
  return a
end)

do H.eq(f(0)[0], 1, "first pointer") end

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i)[0] end
  return s
end
do H.eq(run(10), 20, "updated pointer loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local p = ffi.new("int[1]", {9})
  local g = ffi.callback("int * (int)", function () return p end)
  H.eq(g(0)[0], 9, "new pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/248_j4_ffi_callback_pointer_set_loop ok")
