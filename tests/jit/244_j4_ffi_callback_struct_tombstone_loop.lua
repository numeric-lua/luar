-- jit/244_j4_ffi_callback_struct_tombstone_loop.lua -- retired struct callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/244_j4_ffi_callback_struct_tombstone_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/244_j4_ffi_callback_struct_tombstone_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J244S { int a; int b; };
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local f = ffi.callback("struct J244S (int)", function (n)
  return ffi.new("struct J244S", {n, n + 1})
end)
local cf = ffi.cast("struct J244S (*)(int)", f)

local function run (n)
  local s = 0
  for i = 1, n do
    local r = cf(i)
    s = s + r.a + r.b
  end
  return s
end

do H.eq(run(10), 120, "live struct loop") end
do
  f:free()
  H.eq(run(10), 0, "struct tombstone loop")
end

do
  local r = cf(1)
  H.eq(r.a, 0, "struct tombstone a")
  H.eq(r.b, 0, "struct tombstone b")
end

do
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("struct J244S (int)",
                         function (n) return ffi.new("struct J244S", {n + 1, n + 2}) end)
  H.eq(g(1).b, 3, "new struct callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/244_j4_ffi_callback_struct_tombstone_loop ok")
