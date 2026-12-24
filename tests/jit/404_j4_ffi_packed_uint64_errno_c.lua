-- jit/404_j4_ffi_packed_uint64_errno_c.lua -- uint64 callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/404_j4_ffi_packed_uint64_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/404_j4_ffi_packed_uint64_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J404P { char c; int i; } __attribute__((packed));
int helper_cb_j404 (unsigned long long (*)(struct J404P, struct J404P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J404P", {1, 2})
local q2 = ffi.new("struct J404P", {1, 2})
local f = ffi.callback("unsigned long long (struct J404P, struct J404P, int)", function ()
  ffi.errno(4444)
  return 10000000000
end)

do H.eq(lib.helper_cb_j404(f), 4444, "errno from C-invoked uint64 callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(5555)
    error("e404")
  end)
  H.eq(lib.helper_cb_j404(f), 5555, "errno retained on uint64 callback error")
  H.check(ffi.callback_error():find("e404", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("unsigned long long (struct J404P, struct J404P, int)", function ()
    ffi.errno(6666)
    return 9000000000
  end)
  H.eq(lib.helper_cb_j404(g), 6666, "new uint64 callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/404_j4_ffi_packed_uint64_errno_c ok")
