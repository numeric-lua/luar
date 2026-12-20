-- jit/323_j4_ffi_packed_mixed_errno_error.lua -- mixed packed errno error.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/323_j4_ffi_packed_mixed_errno_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/323_j4_ffi_packed_mixed_errno_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J323P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J323P", {1, 2})
local f = ffi.callback("int * (int, struct J323P)", function ()
  ffi.errno(88)
  error("e323")
end)

do H.eq(f(1, q), nil, "erroring mixed packed callback returns NULL") end
do H.eq(ffi.errno(), 88, "errno remains visible") end
do H.check(ffi.callback_error():find("e323", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int * (int, struct J323P)",
                         function () return arr + 1 end)
  H.eq(g(1, q)[0], 8, "new mixed packed pointer callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/323_j4_ffi_packed_mixed_errno_error ok")
