-- jit/234_j4_ffi_callback_error_then_tombstone.lua -- error loop followed by
-- retirement.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/234_j4_ffi_callback_error_then_tombstone: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/234_j4_ffi_callback_error_then_tombstone: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (int)", function () error("e234") end)
local cf = ffi.cast("int (*)(int)", f)
local function run (n)
  local s = 0
  for i = 1, n do s = s + cf(i) end
  return s
end

do H.eq(run(10), 0, "error loop") end
do H.check(ffi.callback_error():find("e234", 1, true) ~= nil, "error report") end

do
  f:free()
  H.eq(run(10), 0, "tombstone loop after error")
end

do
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
print("jit/234_j4_ffi_callback_error_then_tombstone ok")
