-- jit/231_j4_ffi_callback_set_loop.lua -- receiver replacement during a hot loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/231_j4_ffi_callback_set_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/231_j4_ffi_callback_set_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J231P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J231P", {1, 2})
local f
f = ffi.callback("int (struct J231P, int)", function (v, n)
  f:set(function (w, m) return w.c + m end)
  return n
end)

do H.eq(f(p, 1), 1, "first call returns") end

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(p, i) end
  return s
end
do H.eq(run(10), 65, "loop with updated receiver") end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J231P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/231_j4_ffi_callback_set_loop ok")
