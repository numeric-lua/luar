-- jit/407_j4_ffi_packed_mixed_void_errno_c.lua -- mixed void errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/407_j4_ffi_packed_mixed_void_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/407_j4_ffi_packed_mixed_void_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J407P { char c; int i; } __attribute__((packed));
int helper_cb_j407 (void (*)(int, struct J407P, struct J407P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J407P", {1, 2})
local q2 = ffi.new("struct J407P", {1, 2})
local f = ffi.callback("void (int, struct J407P, struct J407P)", function ()
  ffi.errno(1010)
end)

do H.eq(lib.helper_cb_j407(f), 1010, "errno from C-invoked mixed void callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2020)
    error("e407")
  end)
  H.eq(lib.helper_cb_j407(f), 2020, "errno retained on mixed void error")
  H.check(ffi.callback_error():find("e407", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q1, q2) end, "already freed")
end

do
  local g = ffi.callback("void (int, struct J407P, struct J407P)", function ()
    ffi.errno(3030)
  end)
  H.eq(lib.helper_cb_j407(g), 3030, "new mixed void callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/407_j4_ffi_packed_mixed_void_errno_c ok")
