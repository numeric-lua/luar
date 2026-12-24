-- jit/405_j4_ffi_packed_void_errno_c.lua -- void callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/405_j4_ffi_packed_void_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/405_j4_ffi_packed_void_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J405P { char c; int i; } __attribute__((packed));
int helper_cb_j405 (void (*)(struct J405P, struct J405P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J405P", {1, 2})
local q2 = ffi.new("struct J405P", {1, 2})
local f = ffi.callback("void (struct J405P, struct J405P, int)", function ()
  ffi.errno(1357)
end)

do H.eq(lib.helper_cb_j405(f), 1357, "errno from C-invoked void callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2468)
    error("e405")
  end)
  H.eq(lib.helper_cb_j405(f), 2468, "errno retained on void callback error")
  H.check(ffi.callback_error():find("e405", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("void (struct J405P, struct J405P, int)", function ()
    ffi.errno(3579)
  end)
  H.eq(lib.helper_cb_j405(g), 3579, "new void callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/405_j4_ffi_packed_void_errno_c ok")
