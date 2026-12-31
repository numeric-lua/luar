-- jit/555_j4_ffi_packed_mixed_bool_return.lua -- mixed bool return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/555_j4_ffi_packed_mixed_bool_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/555_j4_ffi_packed_mixed_bool_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J555P { char c; int i; } __attribute__((packed));
void helper_set_cb_j555 (bool (*)(int, struct J555P));
int helper_call_cb_j555 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return k > p.i
  end
end

local p = ffi.new("struct J555P", { 1, 2 })
local f = ffi.callback("bool (int, struct J555P)", make())
lib.helper_set_cb_j555(f)

do
  H.eq(f(3, p), 1, "direct mixed bool return true numeric")
  H.eq(f(1, p), 0, "direct mixed bool return false numeric")
end

do
  H.eq(lib.helper_call_cb_j555(3), 1, "C mixed bool return true")
  H.eq(lib.helper_call_cb_j555(1), 0, "C mixed bool return false")
end

do
  local msg = "r555\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j555(3), 0, "C mixed bool error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed bool return NUL length")
  H.eq(e, msg, "mixed bool return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j555(3), 1, "C mixed bool return recovered")
  f:free()
  H.raises(function () return f(3, p) end, "already freed")
  H.eq(lib.helper_call_cb_j555(3), 0, "C mixed bool return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/555_j4_ffi_packed_mixed_bool_return ok")
