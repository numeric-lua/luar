-- jit/428_j4_ffi_packed_three_enum_errno_c.lua -- 3 packed enum errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/428_j4_ffi_packed_three_enum_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/428_j4_ffi_packed_three_enum_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J428E { J428_A = 1, J428_B = 2 };
struct J428P { char c; int i; } __attribute__((packed));
int helper_cb_j428 (int (*)(struct J428P, struct J428P, struct J428P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J428P", {1, 2})
local q2 = ffi.new("struct J428P", {3, 4})
local q3 = ffi.new("struct J428P", {5, 6})
local f = ffi.callback("enum J428E (struct J428P, struct J428P, struct J428P)", function ()
  ffi.errno(1590)
  return ffi.cast("enum J428E", 2)
end)

do H.eq(lib.helper_cb_j428(f), 1590, "errno from 3-packed enum callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2600)
    error("e428")
  end)
  H.eq(lib.helper_cb_j428(f), 2600, "errno retained on 3-packed enum error")
  H.check(ffi.callback_error():find("e428", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("enum J428E (struct J428P, struct J428P, struct J428P)", function ()
    ffi.errno(3710)
    return ffi.cast("enum J428E", 1)
  end)
  H.eq(lib.helper_cb_j428(g), 3710, "new 3-packed enum errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/428_j4_ffi_packed_three_enum_errno_c ok")
