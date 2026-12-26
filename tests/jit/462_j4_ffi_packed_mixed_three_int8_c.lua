-- jit/462_j4_ffi_packed_mixed_three_int8_c.lua -- scalar+3 packed int8.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/462_j4_ffi_packed_mixed_three_int8_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/462_j4_ffi_packed_mixed_three_int8_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J462P { char c; int i; } __attribute__((packed));
void helper_set_cb_j462 (signed char (*)(struct J462P, struct J462P, struct J462P, int));
signed char helper_call_cb_j462 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J462P", {1, 2})
local q2 = ffi.new("struct J462P", {3, 4})
local q3 = ffi.new("struct J462P", {5, 6})
local f
f = ffi.callback("signed char (struct J462P, struct J462P, struct J462P, int)", function ()
  f:free()
  return 250
end)

do
  lib.helper_set_cb_j462(f)
  H.eq(lib.helper_call_cb_j462(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 250 end)
  H.eq(lib.helper_call_cb_j462(), -6, "recovered scalar+3 packed int8 in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j462(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("signed char (struct J462P, struct J462P, struct J462P, int)",
                         function () return 127 end)
  lib.helper_set_cb_j462(g)
  H.eq(lib.helper_call_cb_j462(), 127, "replacement scalar+3 packed int8 in C")
  g:free()
  H.eq(lib.helper_call_cb_j462(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/462_j4_ffi_packed_mixed_three_int8_c ok")
