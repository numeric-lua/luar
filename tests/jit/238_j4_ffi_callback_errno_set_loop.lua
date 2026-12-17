-- jit/238_j4_ffi_callback_errno_set_loop.lua -- errno with receiver swap in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/238_j4_ffi_callback_errno_set_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/238_j4_ffi_callback_errno_set_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J238P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J238P", {1, 2})
local f
f = ffi.callback("int (struct J238P, int)", function (v, n)
  ffi.errno(n)
  f:set(function (w, m)
    ffi.errno(100 + m)
    return w.c + m
  end)
  return n
end)

do H.eq(f(p, 1), 1, "first receiver") end

do
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 65, "updated loop sum")
  H.eq(ffi.errno(), 110, "updated last errno")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J238P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/238_j4_ffi_callback_errno_set_loop ok")
