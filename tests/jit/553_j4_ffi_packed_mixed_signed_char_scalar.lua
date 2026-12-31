-- jit/553_j4_ffi_packed_mixed_signed_char_scalar.lua -- signed char scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/553_j4_ffi_packed_mixed_signed_char_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/553_j4_ffi_packed_mixed_signed_char_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J553P { char c; int i; } __attribute__((packed));
void helper_set_cb_j553 (int (*)(signed char, struct J553P));
int helper_call_cb_j553 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (b, p)
    return b + p.c + p.i
  end
end

local p = ffi.new("struct J553P", { 1, 2 })
local f = ffi.callback("int (signed char, struct J553P)", make())
lib.helper_set_cb_j553(f)

do H.eq(f(-5, p), -2, "direct mixed signed char scalar") end
do H.eq(lib.helper_call_cb_j553(), -2, "C mixed signed char scalar") end

do
  local msg = "x553\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j553(), 0, "C mixed signed char error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed signed char NUL length")
  H.eq(e, msg, "mixed signed char NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j553(), -2, "C mixed signed char recovered")
  f:free()
  H.raises(function () return f(-5, p) end, "already freed")
  H.eq(lib.helper_call_cb_j553(), 0, "C mixed signed char tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/553_j4_ffi_packed_mixed_signed_char_scalar ok")
