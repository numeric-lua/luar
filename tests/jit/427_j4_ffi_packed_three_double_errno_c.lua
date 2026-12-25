-- jit/427_j4_ffi_packed_three_double_errno_c.lua -- 3 packed double errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/427_j4_ffi_packed_three_double_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/427_j4_ffi_packed_three_double_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J427P { char c; int i; } __attribute__((packed));
int helper_cb_j427 (double (*)(struct J427P, struct J427P, struct J427P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J427P", {1, 2})
local q2 = ffi.new("struct J427P", {3, 4})
local q3 = ffi.new("struct J427P", {5, 6})
local f = ffi.callback("double (struct J427P, struct J427P, struct J427P)", function ()
  ffi.errno(1470)
  return 2.5
end)

do H.eq(lib.helper_cb_j427(f), 1470, "errno from 3-packed double callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2580)
    error("e427")
  end)
  H.eq(lib.helper_cb_j427(f), 2580, "errno retained on 3-packed double error")
  H.check(ffi.callback_error():find("e427", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("double (struct J427P, struct J427P, struct J427P)", function ()
    ffi.errno(3690)
    return 3.5
  end)
  H.eq(lib.helper_cb_j427(g), 3690, "new 3-packed double errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/427_j4_ffi_packed_three_double_errno_c ok")
