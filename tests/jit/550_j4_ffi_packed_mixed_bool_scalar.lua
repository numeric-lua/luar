-- jit/550_j4_ffi_packed_mixed_bool_scalar.lua -- mixed bool scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/550_j4_ffi_packed_mixed_bool_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/550_j4_ffi_packed_mixed_bool_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J550P { char c; int i; } __attribute__((packed));
void helper_set_cb_j550 (int (*)(bool, struct J550P));
int helper_call_cb_j550 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (b, p)
    if type(b) ~= "boolean" then return -1 end
    return (b and 4 or 0) + p.c + p.i
  end
end

local p = ffi.new("struct J550P", { 1, 2 })
local f = ffi.callback("int (bool, struct J550P)", make())
lib.helper_set_cb_j550(f)

do
  H.eq(f(true, p), 7, "direct mixed bool true")
  H.eq(f(false, p), 3, "direct mixed bool false")
end

do
  H.eq(lib.helper_call_cb_j550(1), 7, "C mixed bool true")
  H.eq(lib.helper_call_cb_j550(0), 3, "C mixed bool false")
end

do
  local msg = "b550\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j550(1), 0, "C mixed bool error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed bool NUL length")
  H.eq(e, msg, "mixed bool NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j550(1), 7, "C mixed bool recovered")
  f:free()
  H.raises(function () return f(true, p) end, "already freed")
  H.eq(lib.helper_call_cb_j550(1), 0, "C mixed bool tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/550_j4_ffi_packed_mixed_bool_scalar ok")
