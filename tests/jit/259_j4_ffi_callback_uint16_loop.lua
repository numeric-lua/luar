-- jit/259_j4_ffi_callback_uint16_loop.lua -- uint16-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/259_j4_ffi_callback_uint16_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/259_j4_ffi_callback_uint16_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "typedef unsigned short j259_u16;"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("j259_u16 (int)", function (n)
  return ffi.cast("j259_u16", n)
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "uint16 callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return ffi.cast("j259_u16", 65530 + n) end)
  H.eq(run(10), 327675, "uint16 wrap loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("j259_u16 (int)",
                         function (n) return ffi.cast("j259_u16", n + 1) end)
  H.eq(g(1), 2, "new uint16 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/259_j4_ffi_callback_uint16_loop ok")
