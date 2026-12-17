-- jit/250_j4_ffi_callback_double_loop.lua -- double-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/250_j4_ffi_callback_double_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/250_j4_ffi_callback_double_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("double (int)", function (n) return n * 0.5 end)

local function run (n)
  local s = 0.0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 27.5, "double callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return n * 2.0 end)
  H.eq(run(5), 30.0, "updated double loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("double (int)", function (n) return n + 0.25 end)
  H.eq(g(1), 1.25, "new double callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/250_j4_ffi_callback_double_loop ok")
