-- jit/232_j4_ffi_callback_tombstone_loop.lua -- retired callback in loops.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/232_j4_ffi_callback_tombstone_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/232_j4_ffi_callback_tombstone_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local f = ffi.callback("int (int)", function (x) return x end)
local cf = ffi.cast("int (*)(int)", f)

local function run (n)
  local s = 0
  for i = 1, n do s = s + cf(i) end
  return s
end

do H.eq(run(10), 55, "live callback loop") end
do
  f:free()
  H.eq(run(10), 0, "tombstone loop")
end

do
  H.eq(cf(1), 0, "tombstone single")
end

do
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x * 2 end)
  H.eq(g(3), 6, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/232_j4_ffi_callback_tombstone_loop ok")
