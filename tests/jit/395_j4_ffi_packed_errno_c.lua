-- jit/395_j4_ffi_packed_errno_c.lua -- errno from packed callback invoked by C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/395_j4_ffi_packed_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/395_j4_ffi_packed_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J395P { char c; int i; } __attribute__((packed));
int helper_cb_j395 (int (*)(struct J395P, struct J395P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J395P", {1, 2})
local q2 = ffi.new("struct J395P", {3, 4})
local f = ffi.callback("int (struct J395P, struct J395P, int)",
                       function (a, b, k)
  ffi.errno(777)
  return a.c + b.i + k
end)

do H.eq(lib.helper_cb_j395(f), 777, "errno from C-invoked packed callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(888)
    error("e395")
  end)
  H.eq(lib.helper_cb_j395(f), 888, "errno retained on packed callback error")
  H.check(ffi.callback_error():find("e395", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("int (struct J395P, struct J395P, int)", function ()
    ffi.errno(999)
    return 1
  end)
  H.eq(lib.helper_cb_j395(g), 999, "new packed callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/395_j4_ffi_packed_errno_c ok")
