-- jit/406_j4_ffi_packed_three_void_errno_c.lua -- 3 packed void errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/406_j4_ffi_packed_three_void_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/406_j4_ffi_packed_three_void_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J406P { char c; int i; } __attribute__((packed));
int helper_cb_j406 (void (*)(struct J406P, struct J406P, struct J406P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J406P", {1, 2})
local q2 = ffi.new("struct J406P", {3, 4})
local q3 = ffi.new("struct J406P", {5, 6})
local f = ffi.callback("void (struct J406P, struct J406P, struct J406P)", function ()
  ffi.errno(4680)
end)

do H.eq(lib.helper_cb_j406(f), 4680, "errno from C-invoked 3-packed void callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(5790)
    error("e406")
  end)
  H.eq(lib.helper_cb_j406(f), 5790, "errno retained on 3-packed void error")
  H.check(ffi.callback_error():find("e406", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("void (struct J406P, struct J406P, struct J406P)", function ()
    ffi.errno(6800)
  end)
  H.eq(lib.helper_cb_j406(g), 6800, "new 3-packed void callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/406_j4_ffi_packed_three_void_errno_c ok")
