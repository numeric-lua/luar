-- jit/397_j4_ffi_packed_bool_errno_c.lua -- bool callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/397_j4_ffi_packed_bool_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/397_j4_ffi_packed_bool_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J397P { char c; int i; } __attribute__((packed));
int helper_cb_j397 (int (*)(struct J397P, struct J397P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J397P", {1, 2})
local q2 = ffi.new("struct J397P", {1, 2})
local f = ffi.callback("_Bool (struct J397P, struct J397P, int)", function ()
  ffi.errno(4444)
  return true
end)

do H.eq(lib.helper_cb_j397(f), 4444, "errno from C-invoked bool callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(5555)
    error("e397")
  end)
  H.eq(lib.helper_cb_j397(f), 5555, "errno retained on bool callback error")
  H.check(ffi.callback_error():find("e397", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("_Bool (struct J397P, struct J397P, int)", function ()
    ffi.errno(6666)
    return false
  end)
  H.eq(lib.helper_cb_j397(g), 6666, "new bool callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/397_j4_ffi_packed_bool_errno_c ok")
