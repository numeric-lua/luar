-- jit/554_j4_ffi_packed_mixed_enum_scalar.lua -- enum scalar mixed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/554_j4_ffi_packed_mixed_enum_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/554_j4_ffi_packed_mixed_enum_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J554E { J554_NEG = -5, J554_POS = 2 };
struct J554P { char c; int i; } __attribute__((packed));
void helper_set_cb_j554 (int (*)(enum J554E, struct J554P));
int helper_call_cb_j554 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (e, p)
    return e + p.c + p.i
  end
end

local p = ffi.new("struct J554P", { 1, 2 })
local f = ffi.callback("int (enum J554E, struct J554P)", make())
lib.helper_set_cb_j554(f)

do H.eq(f(-5, p), -2, "direct mixed enum scalar") end
do H.eq(lib.helper_call_cb_j554(), -2, "C mixed enum scalar") end

do
  local msg = "e554\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j554(), 0, "C mixed enum error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed enum NUL length")
  H.eq(e, msg, "mixed enum NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j554(), -2, "C mixed enum recovered")
  f:free()
  H.raises(function () return f(-5, p) end, "already freed")
  H.eq(lib.helper_call_cb_j554(), 0, "C mixed enum tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/554_j4_ffi_packed_mixed_enum_scalar ok")
