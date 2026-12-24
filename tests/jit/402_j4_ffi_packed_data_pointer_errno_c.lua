-- jit/402_j4_ffi_packed_data_pointer_errno_c.lua -- data pointer errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/402_j4_ffi_packed_data_pointer_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/402_j4_ffi_packed_data_pointer_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J402P { char c; int i; } __attribute__((packed));
int helper_cb_j402 (int * (*)(struct J402P, struct J402P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q1 = ffi.new("struct J402P", {1, 2})
local q2 = ffi.new("struct J402P", {1, 2})
local f = ffi.callback("int * (struct J402P, struct J402P, int)", function ()
  ffi.errno(1001)
  return arr
end)

do H.eq(lib.helper_cb_j402(f), 1001, "errno from C-invoked data pointer callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2002)
    error("e402")
  end)
  H.eq(lib.helper_cb_j402(f), 2002, "errno retained on data pointer callback error")
  H.check(ffi.callback_error():find("e402", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("int * (struct J402P, struct J402P, int)", function ()
    ffi.errno(3003)
    return arr
  end)
  H.eq(lib.helper_cb_j402(g), 3003, "new data pointer callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/402_j4_ffi_packed_data_pointer_errno_c ok")
