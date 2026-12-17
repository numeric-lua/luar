-- jit/242_j4_ffi_callback_union_error_loop.lua -- union callback error in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/242_j4_ffi_callback_union_error_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/242_j4_ffi_callback_union_error_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
union J242U { int i; double d; };
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("union J242U (int)", function () error("e242") end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i).i end
  return s
end

do H.eq(run(10), 0, "erroring union loop") end
do H.check(ffi.callback_error():find("e242", 1, true) ~= nil, "error report") end

do
  f:set(function (n) return ffi.new("union J242U", {i = n}) end)
  H.eq(run(10), 55, "recovered union loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("union J242U (int)",
                         function (n) return ffi.new("union J242U", {i = n + 1}) end)
  H.eq(g(1).i, 2, "new union callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/242_j4_ffi_callback_union_error_loop ok")
