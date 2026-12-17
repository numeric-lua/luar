-- jit/236_j4_ffi_callback_set_chain.lua -- chained receiver replacement.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/236_j4_ffi_callback_set_chain: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/236_j4_ffi_callback_set_chain: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J236P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local p = ffi.new("struct J236P", {1, 2})
local f
f = ffi.callback("int (struct J236P, int)", function (v, n)
  f:set(function (w, m)
    f:set(function (u, k) return u.i + k end)
    return w.c + m
  end)
  return n
end)

do H.eq(f(p, 1), 1, "first receiver") end

do
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 74, "second receiver")
end

do
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 75, "third receiver")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J236P)", function (v) return v.c end)
  H.eq(g(p), 1, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/236_j4_ffi_callback_set_chain ok")
