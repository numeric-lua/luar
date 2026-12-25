-- jit/438_j4_ffi_packed_three_uint16_errno_c.lua -- 3 packed uint16 errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/438_j4_ffi_packed_three_uint16_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/438_j4_ffi_packed_three_uint16_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J438P { char c; int i; } __attribute__((packed));
int helper_cb_j438 (unsigned short (*)(struct J438P, struct J438P, struct J438P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J438P", {1, 2})
local q2 = ffi.new("struct J438P", {3, 4})
local q3 = ffi.new("struct J438P", {5, 6})
local f = ffi.callback("unsigned short (struct J438P, struct J438P, struct J438P)", function ()
  ffi.errno(2626)
  return 7
end)

do H.eq(lib.helper_cb_j438(f), 2626, "errno from 3-packed uint16 callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(3737)
    error("e438")
  end)
  H.eq(lib.helper_cb_j438(f), 3737, "errno retained on 3-packed uint16 error")
  H.check(ffi.callback_error():find("e438", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("unsigned short (struct J438P, struct J438P, struct J438P)", function ()
    ffi.errno(4848)
    return -2
  end)
  H.eq(lib.helper_cb_j438(g), 4848, "new 3-packed uint16 errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/438_j4_ffi_packed_three_uint16_errno_c ok")
