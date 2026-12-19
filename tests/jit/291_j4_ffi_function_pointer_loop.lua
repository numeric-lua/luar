-- jit/291_j4_ffi_function_pointer_loop.lua -- function pointer callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/291_j4_ffi_function_pointer_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/291_j4_ffi_function_pointer_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)
local f = ffi.callback("int (* (int))(int)", function () return a end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(1)(-i) end
  return s
end

do H.eq(run(10), 55, "fn pointer loop") end

do
  f:set(function () return p end)
  local fails = 0
  for _ = 1, 5 do
    if not pcall(function () return f(1)(1) end) then fails = fails + 1 end
  end
  H.eq(fails, 5, "NULL fn loop rejected")
end

do
  f:set(function () return a end)
  H.eq(run(5), 15, "restored fn pointer loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/291_j4_ffi_function_pointer_loop ok")
