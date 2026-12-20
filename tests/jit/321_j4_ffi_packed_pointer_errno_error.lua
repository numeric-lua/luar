-- jit/321_j4_ffi_packed_pointer_errno_error.lua -- packed errno before error.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/321_j4_ffi_packed_pointer_errno_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/321_j4_ffi_packed_pointer_errno_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J321P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J321P", {1, 2})
local f = ffi.callback("int * (struct J321P)", function ()
  ffi.errno(66)
  error("e321")
end)

do H.eq(f(q), nil, "erroring packed pointer callback returns NULL") end
do H.eq(ffi.errno(), 66, "errno remains visible") end
do H.check(ffi.callback_error():find("e321", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int * (struct J321P)", function () return arr + 1 end)
  H.eq(g(q)[0], 8, "new packed pointer callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/321_j4_ffi_packed_pointer_errno_error ok")
