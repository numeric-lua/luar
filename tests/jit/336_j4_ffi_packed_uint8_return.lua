-- jit/336_j4_ffi_packed_uint8_return.lua -- packed callback uint8 return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/336_j4_ffi_packed_uint8_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/336_j4_ffi_packed_uint8_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
typedef unsigned char j336_u8;
struct J336P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J336P", {1, 2})
local f = ffi.callback("j336_u8 (struct J336P)", function () return 255 end)

do H.eq(f(q), 255, "255 stays uint8 255") end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, 2550, "packed uint8 loop")
end

do
  f:set(function () return -1 end)
  H.eq(f(q), 255, "-1 narrows to uint8 255")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("j336_u8 (struct J336P)", function () return 7 end)
  H.eq(g(q), 7, "new packed uint8 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/336_j4_ffi_packed_uint8_return ok")
