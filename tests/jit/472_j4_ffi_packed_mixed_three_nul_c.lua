-- jit/472_j4_ffi_packed_mixed_three_nul_c.lua -- NUL errors mixed 3 packed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/472_j4_ffi_packed_mixed_three_nul_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/472_j4_ffi_packed_mixed_three_nul_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J472P { char c; int i; } __attribute__((packed));
void helper_set_cb_j453 (int (*)(struct J472P, struct J472P, struct J472P, int));
int helper_call_cb_j453 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J472P", {1, 2})
local q2 = ffi.new("struct J472P", {3, 4})
local q3 = ffi.new("struct J472P", {5, 6})
local f = ffi.callback("int (struct J472P, struct J472P, struct J472P, int)", function ()
  error("a\0b", 0)
end)

do
  H.eq(f(q1, q2, q3, 7), 0, "direct NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 3, "direct NUL length")
  H.eq(e, "a\0b", "direct NUL kept")
  H.eq(ffi.callback_error(), nil, "direct NUL consumed")
end

do
  lib.helper_set_cb_j453(f)
  H.eq(lib.helper_call_cb_j453(), 0, "C NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 3, "C NUL length")
  H.eq(e, "a\0b", "C NUL kept")
end

do
  local long = string.rep("A\0B", 100)
  f:set(function () error(long, 0) end)
  H.eq(lib.helper_call_cb_j453(), 0, "C long NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 300, "C long NUL length")
  H.eq(e, long, "C long NUL kept")
end

do
  f:set(function () error("s\0t", 0) end)
  H.eq(f(q1, q2, q3, 7), 0, "set NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 3, "set NUL length")
  H.eq(e, "s\0t", "set NUL kept")
end

do
  f:set(function () return 1 end)
  lib.helper_set_cb_j453(f)
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j453(), 0, "C tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/472_j4_ffi_packed_mixed_three_nul_c ok")
