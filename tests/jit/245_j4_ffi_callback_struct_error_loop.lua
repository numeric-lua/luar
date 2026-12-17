-- jit/245_j4_ffi_callback_struct_error_loop.lua -- struct callback error loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/245_j4_ffi_callback_struct_error_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/245_j4_ffi_callback_struct_error_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J245S { int a; int b; };
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("struct J245S (int)", function () error("e245") end)

local function run (n)
  local s = 0
  for i = 1, n do
    local r = f(i)
    s = s + r.a + r.b
  end
  return s
end

do H.eq(run(10), 0, "erroring struct loop") end
do H.check(ffi.callback_error():find("e245", 1, true) ~= nil, "error report") end

do
  f:set(function (n) return ffi.new("struct J245S", {n, n + 1}) end)
  H.eq(run(10), 120, "recovered struct loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("struct J245S (int)",
                         function (n) return ffi.new("struct J245S", {n + 1, n + 2}) end)
  H.eq(g(1).b, 3, "new struct callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/245_j4_ffi_callback_struct_error_loop ok")
