-- jit/426_j4_ffi_packed_three_float_errno_c.lua -- 3 packed float errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/426_j4_ffi_packed_three_float_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/426_j4_ffi_packed_three_float_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J426P { char c; int i; } __attribute__((packed));
int helper_cb_j426 (float (*)(struct J426P, struct J426P, struct J426P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J426P", {1, 2})
local q2 = ffi.new("struct J426P", {3, 4})
local q3 = ffi.new("struct J426P", {5, 6})
local f = ffi.callback("float (struct J426P, struct J426P, struct J426P)", function ()
  ffi.errno(1357)
  return 2.5
end)

do H.eq(lib.helper_cb_j426(f), 1357, "errno from 3-packed float callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2468)
    error("e426")
  end)
  H.eq(lib.helper_cb_j426(f), 2468, "errno retained on 3-packed float error")
  H.check(ffi.callback_error():find("e426", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("float (struct J426P, struct J426P, struct J426P)", function ()
    ffi.errno(3579)
    return 3.5
  end)
  H.eq(lib.helper_cb_j426(g), 3579, "new 3-packed float errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/426_j4_ffi_packed_three_float_errno_c ok")
