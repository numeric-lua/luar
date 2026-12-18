-- jit/269_j4_ffi_callback_void_pointer.lua -- void-pointer callback returns.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/269_j4_ffi_callback_void_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/269_j4_ffi_callback_void_pointer: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local f = ffi.callback("void * (int)", function () return arr end)
do H.eq(ffi.cast("int *", f(1))[0], 7, "initial void pointer") end

do
  f:set(function () return nil end)
  H.eq(f(1), nil, "nil void pointer")
end

do
  local other = ffi.new("int[1]", {9})
  f:set(function () return other end)
  H.eq(ffi.cast("int *", f(1))[0], 9, "updated void pointer")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("void * (int)", function () return arr + 1 end)
  H.eq(ffi.cast("int *", g(1))[0], 8, "new void pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/269_j4_ffi_callback_void_pointer ok")
