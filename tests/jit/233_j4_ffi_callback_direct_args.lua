-- jit/233_j4_ffi_callback_direct_args.lua -- direct packed callbacks receive
-- Lua arguments unchanged.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/233_j4_ffi_callback_direct_args: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/233_j4_ffi_callback_direct_args: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J233P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (struct J233P, int)", function (v, n)
  return v.c + v.i + n
end)

local t = {c = 1, i = 2}
local function run (n)
  local s = 0
  for i = 1, n do s = s + f(t, i) end
  return s
end

do H.eq(f(t, 1), 4, "direct call with table") end
do H.eq(run(10), 85, "table argument loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(t, 1) end, "already freed")
end

do
  local p = ffi.new("struct J233P", {3, 4})
  local g = ffi.callback("int (struct J233P, int)",
                         function (v, n) return v.i + n end)
  H.eq(g(p, 2), 6, "new callback with cdata")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/233_j4_ffi_callback_direct_args ok")
