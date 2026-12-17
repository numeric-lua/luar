-- jit/255_j4_ffi_callback_uint64_loop.lua -- uint64-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/255_j4_ffi_callback_uint64_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/255_j4_ffi_callback_uint64_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("unsigned long long (int)", function (n)
  return ffi.cast("unsigned long long", n)
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "uint64 callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return ffi.cast("unsigned long long", n * 2) end)
  H.eq(run(5), 30, "updated uint64 loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("unsigned long long (int)",
                         function (n) return ffi.cast("unsigned long long", n + 1) end)
  H.eq(g(1), 2, "new uint64 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/255_j4_ffi_callback_uint64_loop ok")
