-- jit/560_j4_ffi_packed_mixed_signed_char_return.lua -- signed char return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/560_j4_ffi_packed_mixed_signed_char_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/560_j4_ffi_packed_mixed_signed_char_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J560P { char c; int i; } __attribute__((packed));
void helper_set_cb_j560 (signed char (*)(int, struct J560P));
int helper_call_cb_j560 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return k
  end
end

local p = ffi.new("struct J560P", { 1, 2 })
local f = ffi.callback("signed char (int, struct J560P)", make())
lib.helper_set_cb_j560(f)

do
  H.eq(f(300, p), 44, "direct signed char return narrows 300")
  H.eq(f(-2, p), -2, "direct signed char return negative")
end

do
  H.eq(lib.helper_call_cb_j560(300), 44, "C signed char return narrows 300")
  H.eq(lib.helper_call_cb_j560(-2), -2, "C signed char return negative")
end

do
  local msg = "s560\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j560(300), 0, "C signed char error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "signed char return NUL length")
  H.eq(e, msg, "signed char return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j560(300), 44, "C signed char return recovered")
  f:free()
  H.raises(function () return f(300, p) end, "already freed")
  H.eq(lib.helper_call_cb_j560(300), 0, "C signed char return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/560_j4_ffi_packed_mixed_signed_char_return ok")
