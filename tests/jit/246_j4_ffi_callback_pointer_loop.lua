-- jit/246_j4_ffi_callback_pointer_loop.lua -- pointer-return callback in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/246_j4_ffi_callback_pointer_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/246_j4_ffi_callback_pointer_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local arr = ffi.new("int[3]", {10, 20, 30})
local f = ffi.callback("int * (int)", function (i)
  return arr + (i % 3)
end)
local cf = ffi.cast("int * (*)(int)", f)

local function run (n)
  local s = 0
  for i = 0, n - 1 do s = s + cf(i)[0] end
  return s
end

do H.eq(run(9), 180, "live pointer loop") end
do
  f:free()
  H.eq(cf(0), nil, "pointer tombstone")
end

do
  H.raises(function () return f(1) end, "already freed")
end

do
  local p = ffi.new("int[1]", {7})
  local g = ffi.callback("int * (int)", function () return p end)
  H.eq(g(0)[0], 7, "new pointer callback")
  g:free()
end

do
  H.raises(function () return cf(1)[0] end, "NULL pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/246_j4_ffi_callback_pointer_loop ok")
