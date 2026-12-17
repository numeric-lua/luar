-- jit/252_j4_ffi_callback_bool_loop.lua -- bool-return callback loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/252_j4_ffi_callback_bool_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/252_j4_ffi_callback_bool_loop: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("_Bool (int)", function (n) return n % 2 == 0 end)

local function countTrue (n)
  local c = 0
  for i = 1, n do
    if f(i) then c = c + 1 end
  end
  return c
end

do H.eq(countTrue(10), 5, "bool callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return n > 0 end)
  H.eq(countTrue(5), 5, "updated bool loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("_Bool (int)", function () return false end)
  H.eq(g(1), false, "new bool callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/252_j4_ffi_callback_bool_loop ok")
