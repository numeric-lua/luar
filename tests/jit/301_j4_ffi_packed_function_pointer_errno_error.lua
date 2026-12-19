-- jit/301_j4_ffi_packed_function_pointer_errno_error.lua -- packed errno error.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/301_j4_ffi_packed_function_pointer_errno_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/301_j4_ffi_packed_function_pointer_errno_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J301P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J301P", {1, 2})
local f = ffi.callback("int (* (struct J301P))(int)", function ()
  ffi.errno(44)
  error("e301")
end)

do H.eq(f(q), nil, "erroring packed callback returns NULL") end
do H.eq(ffi.errno(), 44, "errno remains visible") end
do H.check(ffi.callback_error():find("e301", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J301P))(int)", function () return a end)
  H.eq(g(q)(-6), 6, "new packed callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/301_j4_ffi_packed_function_pointer_errno_error ok")
