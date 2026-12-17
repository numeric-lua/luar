-- jit/229_j4_ffi_callback_loop_error.lua -- callback error in a hot loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/229_j4_ffi_callback_loop_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/229_j4_ffi_callback_loop_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J229P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J229P", {1, 2})
local f = ffi.callback("int (struct J229P, int)", function (v, n)
  if n == 5 then error("e229") end
  return v.c + n
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(p, i) end
  return s
end

do H.eq(run(10), 59, "loop with contained error") end

do
  H.check(ffi.callback_error():find("e229", 1, true) ~= nil, "error report")
end

do
  f:set(function (v, n) return v.i + n end)
  H.eq(run(4), 18, "recovered loop")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J229P)", function (v) return v.c end)
  H.eq(g(p), 1, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/229_j4_ffi_callback_loop_error ok")
