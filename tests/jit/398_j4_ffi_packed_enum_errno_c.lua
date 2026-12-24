-- jit/398_j4_ffi_packed_enum_errno_c.lua -- enum callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/398_j4_ffi_packed_enum_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/398_j4_ffi_packed_enum_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J398E { J398_A = 1, J398_B = 2 };
struct J398P { char c; int i; } __attribute__((packed));
int helper_cb_j398 (int (*)(struct J398P, struct J398P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J398P", {1, 2})
local q2 = ffi.new("struct J398P", {1, 2})
local f = ffi.callback("enum J398E (struct J398P, struct J398P, int)", function ()
  ffi.errno(7070)
  return ffi.cast("enum J398E", 2)
end)

do H.eq(lib.helper_cb_j398(f), 7070, "errno from C-invoked enum callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(8080)
    error("e398")
  end)
  H.eq(lib.helper_cb_j398(f), 8080, "errno retained on enum callback error")
  H.check(ffi.callback_error():find("e398", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("enum J398E (struct J398P, struct J398P, int)", function ()
    ffi.errno(9090)
    return ffi.cast("enum J398E", 1)
  end)
  H.eq(lib.helper_cb_j398(g), 9090, "new enum callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/398_j4_ffi_packed_enum_errno_c ok")
