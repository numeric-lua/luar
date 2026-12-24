-- jit/399_j4_ffi_packed_float_errno_c.lua -- float callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/399_j4_ffi_packed_float_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/399_j4_ffi_packed_float_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J399P { char c; int i; } __attribute__((packed));
int helper_cb_j399 (float (*)(struct J399P, struct J399P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J399P", {1, 2})
local q2 = ffi.new("struct J399P", {1, 2})
local f = ffi.callback("float (struct J399P, struct J399P, int)", function ()
  ffi.errno(1234)
  return 1.5
end)

do H.eq(lib.helper_cb_j399(f), 1234, "errno from C-invoked float callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2345)
    error("e399")
  end)
  H.eq(lib.helper_cb_j399(f), 2345, "errno retained on float callback error")
  H.check(ffi.callback_error():find("e399", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("float (struct J399P, struct J399P, int)", function ()
    ffi.errno(3456)
    return 2.5
  end)
  H.eq(lib.helper_cb_j399(g), 3456, "new float callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/399_j4_ffi_packed_float_errno_c ok")
