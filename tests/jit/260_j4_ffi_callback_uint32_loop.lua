-- jit/260_j4_ffi_callback_uint32_loop.lua -- int32/uint32 callback loops.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/260_j4_ffi_callback_uint32_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/260_j4_ffi_callback_uint32_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
typedef int j260_i32;
typedef unsigned int j260_u32;
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("j260_i32 (int)", function (n)
  return ffi.cast("j260_i32", n)
end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

do H.eq(run(10), 55, "int32 callback loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local h = ffi.callback("j260_u32 (int)", function (n)
    return ffi.cast("j260_u32", n - 2)
  end)
  local s = 0
  for i = 1, 10 do s = s + h(i) end
  H.eq(s, 4294967331, "uint32 wrap loop")
  h:free()
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("j260_u32 (int)",
                         function (n) return ffi.cast("j260_u32", n + 1) end)
  H.eq(g(1), 2, "new uint32 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/260_j4_ffi_callback_uint32_loop ok")
