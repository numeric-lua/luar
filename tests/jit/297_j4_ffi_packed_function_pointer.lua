-- jit/297_j4_ffi_packed_function_pointer.lua -- packed callback returns fnptr.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/297_j4_ffi_packed_function_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/297_j4_ffi_packed_function_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J297P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J297P", {1, 2})
local f = ffi.callback("int (* (struct J297P))(int)", function () return a end)

do H.eq(f(q)(-3), 3, "packed callback returns function pointer") end

do
  f:set(function () return nil end)
  H.eq(f(q), nil, "packed callback returns NULL")
end

do
  f:set(function () return a end)
  H.eq(f(q)(-4), 4, "packed callback restored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J297P))(int)", function () return a end)
  H.eq(g(q)(-5), 5, "new packed callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/297_j4_ffi_packed_function_pointer ok")
