-- jit/235_j4_ffi_callback_errno_loop.lua -- callback errno in a hot loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/235_j4_ffi_callback_errno_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/235_j4_ffi_callback_errno_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local f = ffi.callback("int (int)", function (x)
  ffi.errno(x)
  return x
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "errno loop sum") end
do H.eq(ffi.errno(), 10, "last callback errno") end

do
  f:set(function (x)
    ffi.errno(100 + x)
    return x * 2
  end)
  H.eq(run(5), 30, "updated errno loop")
  H.eq(ffi.errno(), 105, "updated last errno")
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
print("jit/235_j4_ffi_callback_errno_loop ok")
