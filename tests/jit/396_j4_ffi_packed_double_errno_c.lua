-- jit/396_j4_ffi_packed_double_errno_c.lua -- double callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/396_j4_ffi_packed_double_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/396_j4_ffi_packed_double_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J396P { char c; int i; } __attribute__((packed));
int helper_cb_j396 (double (*)(struct J396P, struct J396P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J396P", {1, 2})
local q2 = ffi.new("struct J396P", {3, 4})
local f = ffi.callback("double (struct J396P, struct J396P, int)", function ()
  ffi.errno(1111)
  return 2.5
end)

do H.eq(lib.helper_cb_j396(f), 1111, "errno from C-invoked double callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2222)
    error("e396")
  end)
  H.eq(lib.helper_cb_j396(f), 2222, "errno retained on double callback error")
  H.check(ffi.callback_error():find("e396", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("double (struct J396P, struct J396P, int)", function ()
    ffi.errno(3333)
    return 3.5
  end)
  H.eq(lib.helper_cb_j396(g), 3333, "new double callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/396_j4_ffi_packed_double_errno_c ok")
