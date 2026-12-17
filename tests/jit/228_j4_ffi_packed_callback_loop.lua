-- jit/228_j4_ffi_packed_callback_loop.lua -- direct packed callback in a loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/228_j4_ffi_packed_callback_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/228_j4_ffi_packed_callback_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J228P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local p = ffi.new("struct J228P", {1, 2})
local f = ffi.callback("int (struct J228P, int)", function (v, n)
  ffi.errno(7)
  return v.c + v.i + n
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(p, i) end
  return s
end

do H.eq(run(1000), 503500, "hot loop sum") end
do H.eq(ffi.errno(), 7, "callback errno visible") end

do
  f:set(function (v, n) return v.i * n end)
  H.eq(run(10), 110, "updated hot loop")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J228P)", function (v) return v.i end)
  H.eq(g(p), 2, "new packed callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/228_j4_ffi_packed_callback_loop ok")
