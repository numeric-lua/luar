-- jit/320_j4_ffi_packed_pointer_errno.lua -- packed pointer + errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/320_j4_ffi_packed_pointer_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/320_j4_ffi_packed_pointer_errno: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J320P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J320P", {1, 2})
local f = ffi.callback("int * (struct J320P)", function ()
  ffi.errno(55)
  return arr
end)

do
  H.eq(f(q)[0], 7, "packed pointer result")
  H.eq(ffi.errno(), 55, "errno visible")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int * (struct J320P)", function () return arr + 1 end)
  H.eq(g(q)[0], 8, "new packed pointer callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/320_j4_ffi_packed_pointer_errno ok")
