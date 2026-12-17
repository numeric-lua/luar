-- jit/243_j4_ffi_callback_union_tombstone_loop.lua -- retired union callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/243_j4_ffi_callback_union_tombstone_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/243_j4_ffi_callback_union_tombstone_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
union J243U { int i; double d; };
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local f = ffi.callback("union J243U (int)", function (n)
  return ffi.new("union J243U", {i = n})
end)
local cf = ffi.cast("union J243U (*)(int)", f)

local function run (n)
  local s = 0
  for i = 1, n do s = s + cf(i).i end
  return s
end

do H.eq(run(10), 55, "live union loop") end
do
  f:free()
  H.eq(run(10), 0, "union tombstone loop")
end

do H.eq(cf(1).i, 0, "union tombstone single") end

do
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("union J243U (int)",
                         function (n) return ffi.new("union J243U", {i = n + 1}) end)
  H.eq(g(1).i, 2, "new union callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/243_j4_ffi_callback_union_tombstone_loop ok")
