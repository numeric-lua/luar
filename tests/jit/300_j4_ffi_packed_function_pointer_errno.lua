-- jit/300_j4_ffi_packed_function_pointer_errno.lua -- packed fnptr + errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/300_j4_ffi_packed_function_pointer_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/300_j4_ffi_packed_function_pointer_errno: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J300P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J300P", {1, 2})
local f = ffi.callback("int (* (struct J300P))(int)", function ()
  ffi.errno(33)
  return a
end)

do
  local p = f(q)
  H.eq(p(-3), 3, "packed callback returns abs")
  H.eq(ffi.errno(), 33, "errno visible")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J300P))(int)", function () return a end)
  H.eq(g(q)(-4), 4, "new packed callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/300_j4_ffi_packed_function_pointer_errno ok")
