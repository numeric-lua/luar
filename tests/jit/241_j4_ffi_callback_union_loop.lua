-- jit/241_j4_ffi_callback_union_loop.lua -- union-return callbacks in loops.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/241_j4_ffi_callback_union_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/241_j4_ffi_callback_union_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
union J241U { int i; double d; };
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("union J241U (int)", function (n)
  return ffi.new("union J241U", {i = n})
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i).i end
  return s
end

do H.eq(run(10), 55, "union return loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (n) return ffi.new("union J241U", {i = n * 2}) end)
  H.eq(run(5), 30, "updated union loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("union J241U (int)",
                         function (n) return ffi.new("union J241U", {i = n + 1}) end)
  H.eq(g(1).i, 2, "new union callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/241_j4_ffi_callback_union_loop ok")
