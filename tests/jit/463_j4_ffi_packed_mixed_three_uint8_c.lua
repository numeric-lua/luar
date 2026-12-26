-- jit/463_j4_ffi_packed_mixed_three_uint8_c.lua -- scalar+3 packed uint8.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/463_j4_ffi_packed_mixed_three_uint8_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/463_j4_ffi_packed_mixed_three_uint8_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J463P { char c; int i; } __attribute__((packed));
void helper_set_cb_j463 (unsigned char (*)(struct J463P, struct J463P, struct J463P, int));
unsigned char helper_call_cb_j463 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J463P", {1, 2})
local q2 = ffi.new("struct J463P", {3, 4})
local q3 = ffi.new("struct J463P", {5, 6})
local f
f = ffi.callback("unsigned char (struct J463P, struct J463P, struct J463P, int)", function ()
  f:free()
  return -1
end)

do
  lib.helper_set_cb_j463(f)
  H.eq(lib.helper_call_cb_j463(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return -1 end)
  H.eq(lib.helper_call_cb_j463(), 255, "recovered scalar+3 packed uint8 in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j463(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("unsigned char (struct J463P, struct J463P, struct J463P, int)",
                         function () return 127 end)
  lib.helper_set_cb_j463(g)
  H.eq(lib.helper_call_cb_j463(), 127, "replacement scalar+3 packed uint8 in C")
  g:free()
  H.eq(lib.helper_call_cb_j463(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/463_j4_ffi_packed_mixed_three_uint8_c ok")
