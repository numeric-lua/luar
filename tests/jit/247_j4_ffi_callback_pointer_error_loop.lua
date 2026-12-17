-- jit/247_j4_ffi_callback_pointer_error_loop.lua -- pointer callback errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/247_j4_ffi_callback_pointer_error_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/247_j4_ffi_callback_pointer_error_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int * (int)", function () error("e247") end)

local function countNil (n)
  local c = 0
  for i = 1, n do
    if f(i) == nil then c = c + 1 end
  end
  return c
end

do H.eq(countNil(10), 10, "erroring pointer loop") end
do H.check(ffi.callback_error():find("e247", 1, true) ~= nil, "error report") end

local arr = ffi.new("int[2]", {3, 4})
do
  f:set(function (i) return arr + ((i - 1) % 2) end)
  local s = 0
  for i = 1, 10 do s = s + f(i)[0] end
  H.eq(s, 35, "recovered pointer loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local p = ffi.new("int[1]", {9})
  local g = ffi.callback("int * (int)", function () return p end)
  H.eq(g(0)[0], 9, "new pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/247_j4_ffi_callback_pointer_error_loop ok")
