-- jit/258_j4_ffi_callback_int16_loop.lua -- int16-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/258_j4_ffi_callback_int16_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/258_j4_ffi_callback_int16_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "typedef short j258_i16;"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("j258_i16 (int)", function (n)
  return ffi.cast("j258_i16", n)
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "int16 callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return ffi.cast("j258_i16", 65530 + n) end)
  H.eq(run(10), -5, "int16 wrap loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("j258_i16 (int)",
                         function (n) return ffi.cast("j258_i16", n + 1) end)
  H.eq(g(1), 2, "new int16 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/258_j4_ffi_callback_int16_loop ok")
