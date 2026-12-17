-- jit/249_j4_ffi_callback_pointer_recursive.lua -- recursive pointer callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/249_j4_ffi_callback_pointer_recursive: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/249_j4_ffi_callback_pointer_recursive: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {5, 6})
local f
f = ffi.callback("int * (int)", function (n)
  if n <= 0 then return arr end
  local p = f(n - 1)
  return p
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(2)[0] end
  return s
end

do H.eq(run(10), 50, "recursive pointer loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function () return arr + 1 end)
  H.eq(run(5), 30, "updated pointer loop")
end

do
  f:free()
  H.raises(function () return f(0) end, "already freed")
end

do
  local p = ffi.new("int[1]", {8})
  local g = ffi.callback("int * (int)", function () return p end)
  H.eq(g(0)[0], 8, "new pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/249_j4_ffi_callback_pointer_recursive ok")
