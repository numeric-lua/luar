-- jit/434_j4_ffi_packed_three_data_pointer_errno_c.lua -- data ptr errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/434_j4_ffi_packed_three_data_pointer_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/434_j4_ffi_packed_three_data_pointer_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J434P { char c; int i; } __attribute__((packed));
int helper_cb_j434 (int * (*)(struct J434P, struct J434P, struct J434P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q1 = ffi.new("struct J434P", {1, 2})
local q2 = ffi.new("struct J434P", {3, 4})
local q3 = ffi.new("struct J434P", {5, 6})
local f = ffi.callback("int * (struct J434P, struct J434P, struct J434P)", function ()
  ffi.errno(2222)
  return arr
end)

do H.eq(lib.helper_cb_j434(f), 2222, "errno from 3-packed data ptr callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(3333)
    error("e434")
  end)
  H.eq(lib.helper_cb_j434(f), 3333, "errno retained on 3-packed data ptr error")
  H.check(ffi.callback_error():find("e434", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("int * (struct J434P, struct J434P, struct J434P)", function ()
    ffi.errno(4444)
    return arr
  end)
  H.eq(lib.helper_cb_j434(g), 4444, "new 3-packed data ptr errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/434_j4_ffi_packed_three_data_pointer_errno_c ok")
