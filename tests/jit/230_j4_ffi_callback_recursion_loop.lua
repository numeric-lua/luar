-- jit/230_j4_ffi_callback_recursion_loop.lua -- recursive packed callback in
-- a hot loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/230_j4_ffi_callback_recursion_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/230_j4_ffi_callback_recursion_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J230P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J230P", {1, 2})
local f
f = ffi.callback("int (struct J230P, int)", function (v, n)
  if n <= 0 then return v.c end
  return 1 + f(v, n - 1)
end)

local function run (n, depth)
  local s = 0
  for _ = 1, n do s = s + f(p, depth) end
  return s
end

do H.eq(run(100, 5), 600, "recursive callback hot loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function (v, n)
    if n == 2 then error("e230") end
    return n
  end)
  H.eq(run(10, 2), 0, "erroring loop")
  H.check(ffi.callback_error():find("e230", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct J230P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/230_j4_ffi_callback_recursion_loop ok")
