-- jit/435_j4_ffi_packed_three_int8_errno_c.lua -- 3 packed int8 errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/435_j4_ffi_packed_three_int8_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/435_j4_ffi_packed_three_int8_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J435P { char c; int i; } __attribute__((packed));
int helper_cb_j435 (signed char (*)(struct J435P, struct J435P, struct J435P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J435P", {1, 2})
local q2 = ffi.new("struct J435P", {3, 4})
local q3 = ffi.new("struct J435P", {5, 6})
local f = ffi.callback("signed char (struct J435P, struct J435P, struct J435P)", function ()
  ffi.errno(2323)
  return 7
end)

do H.eq(lib.helper_cb_j435(f), 2323, "errno from 3-packed int8 callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(3434)
    error("e435")
  end)
  H.eq(lib.helper_cb_j435(f), 3434, "errno retained on 3-packed int8 error")
  H.check(ffi.callback_error():find("e435", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("signed char (struct J435P, struct J435P, struct J435P)", function ()
    ffi.errno(4545)
    return -2
  end)
  H.eq(lib.helper_cb_j435(g), 4545, "new 3-packed int8 errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/435_j4_ffi_packed_three_int8_errno_c ok")
