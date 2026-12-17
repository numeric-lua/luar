-- jit/237_j4_ffi_callback_set_toggle.lua -- alternating receiver replacement.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/237_j4_ffi_callback_set_toggle: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/237_j4_ffi_callback_set_toggle: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J237P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J237P", {1, 2})
local f
local a, b
a = function (v, n)
  f:set(b)
  return v.c
end
b = function (v, n)
  f:set(a)
  return v.i
end
f = ffi.callback("int (struct J237P, int)", a)

do H.eq(f(p, 0), 1, "first receiver") end

do
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 15, "alternating receiver loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J237P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/237_j4_ffi_callback_set_toggle ok")
