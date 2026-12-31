-- jit/556_j4_ffi_packed_mixed_enum_return.lua -- mixed enum return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/556_j4_ffi_packed_mixed_enum_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/556_j4_ffi_packed_mixed_enum_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J556E { J556_NEG = -5, J556_POS = 2 };
struct J556P { char c; int i; } __attribute__((packed));
void helper_set_cb_j556 (enum J556E (*)(int, struct J556P));
int helper_call_cb_j556 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    if k < p.i then return -5 end
    return 2
  end
end

local p = ffi.new("struct J556P", { 1, 2 })
local f = ffi.callback("enum J556E (int, struct J556P)", make())
lib.helper_set_cb_j556(f)

do
  H.eq(f(1, p), -5, "direct mixed enum return neg")
  H.eq(f(3, p), 2, "direct mixed enum return pos")
end

do
  H.eq(lib.helper_call_cb_j556(1), -5, "C mixed enum return neg")
  H.eq(lib.helper_call_cb_j556(3), 2, "C mixed enum return pos")
end

do
  local msg = "s556\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j556(1), 0, "C mixed enum error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed enum return NUL length")
  H.eq(e, msg, "mixed enum return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j556(1), -5, "C mixed enum return recovered")
  f:free()
  H.raises(function () return f(1, p) end, "already freed")
  H.eq(lib.helper_call_cb_j556(1), 0, "C mixed enum return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/556_j4_ffi_packed_mixed_enum_return ok")
