-- jit/458_j4_ffi_packed_mixed_three_bool_c.lua -- scalar+3 packed bool.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/458_j4_ffi_packed_mixed_three_bool_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/458_j4_ffi_packed_mixed_three_bool_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J458P { char c; int i; } __attribute__((packed));
void helper_set_cb_j458 (int (*)(struct J458P, struct J458P, struct J458P, int));
int helper_call_cb_j458 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J458P", {1, 2})
local q2 = ffi.new("struct J458P", {3, 4})
local q3 = ffi.new("struct J458P", {5, 6})
local f
f = ffi.callback("_Bool (struct J458P, struct J458P, struct J458P, int)", function ()
  f:free()
  return true
end)

do
  lib.helper_set_cb_j458(f)
  H.eq(lib.helper_call_cb_j458(), 0, "C self-free returns false")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return true end)
  H.eq(lib.helper_call_cb_j458(), 1, "recovered scalar+3 packed bool in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j458(), 0, "C-held callback tombstone returns false")
  local g = ffi.callback("_Bool (struct J458P, struct J458P, struct J458P, int)",
                         function () return true end)
  lib.helper_set_cb_j458(g)
  H.eq(lib.helper_call_cb_j458(), 1, "replacement scalar+3 packed bool in C")
  g:free()
  H.eq(lib.helper_call_cb_j458(), 0, "replacement tombstone returns false")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/458_j4_ffi_packed_mixed_three_bool_c ok")
