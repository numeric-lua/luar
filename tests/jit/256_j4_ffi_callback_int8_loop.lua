-- jit/256_j4_ffi_callback_int8_loop.lua -- int8-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/256_j4_ffi_callback_int8_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/256_j4_ffi_callback_int8_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "typedef signed char j256_i8;"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("j256_i8 (int)", function (n)
  return ffi.cast("j256_i8", n)
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "int8 callback loop") end
do H.eq(run(20), 210, "int8 range loop") end

do
  f:set(function (n) return ffi.cast("j256_i8", -n) end)
  H.eq(run(5), -15, "updated int8 loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("j256_i8 (int)",
                         function (n) return ffi.cast("j256_i8", n + 1) end)
  H.eq(g(1), 2, "new int8 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/256_j4_ffi_callback_int8_loop ok")
