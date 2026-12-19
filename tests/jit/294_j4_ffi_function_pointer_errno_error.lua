-- jit/294_j4_ffi_function_pointer_errno_error.lua -- errno on fn ptr error.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/294_j4_ffi_function_pointer_errno_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/294_j4_ffi_function_pointer_errno_error: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(7)

local f = ffi.callback("int (* (int))(int)", function ()
  ffi.errno(33)
  error("e294")
end)

do H.eq(f(1), nil, "erroring fn ptr callback returns NULL") end
do H.eq(ffi.errno(), 33, "errno set before error remains") end
do H.check(ffi.callback_error():find("e294", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local a = ffi.cast("int (*)(int)", ffi.C.abs)
  local g = ffi.callback("int (* (int))(int)", function () return a end)
  H.eq(g(1)(-6), 6, "valid fn ptr callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/294_j4_ffi_function_pointer_errno_error ok")
