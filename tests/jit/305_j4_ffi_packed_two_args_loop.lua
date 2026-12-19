-- jit/305_j4_ffi_packed_two_args_loop.lua -- two packed args in a loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/305_j4_ffi_packed_two_args_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/305_j4_ffi_packed_two_args_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J305A { char c; int i; } __attribute__((packed));
struct J305B { int i; char c; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J305A", {1, 2})
local q2 = ffi.new("struct J305B", {3, 4})
local f = ffi.callback("int (struct J305A, struct J305B)",
                       function (a, b) return a.c + b.i end)

local function run (n)
  local s = 0
  for _ = 1, n do s = s + f(q1, q2) end
  return s
end

do H.eq(f(q1, q2), 4, "two packed args direct") end
do H.eq(run(10), 40, "two packed args loop") end

do
  f:set(function (a, b) return a.i + b.c end)
  H.eq(run(5), 30, "updated two packed args loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

do
  local g = ffi.callback("int (struct J305A, struct J305B)",
                         function (a, b) return a.c + b.c end)
  H.eq(g(q1, q2), 5, "new two packed args callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/305_j4_ffi_packed_two_args_loop ok")
