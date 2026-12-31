-- jit/552_j4_ffi_packed_mixed_long_long_scalar.lua -- 64-bit scalar mixed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/552_j4_ffi_packed_mixed_long_long_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/552_j4_ffi_packed_mixed_long_long_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J552P { char c; int i; } __attribute__((packed));
void helper_set_cb_j552 (long long (*)(long long, struct J552P));
long long helper_call_cb_j552 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return k + p.i
  end
end

local p = ffi.new("struct J552P", { 1, 2 })
local f = ffi.callback("long long (long long, struct J552P)", make())
lib.helper_set_cb_j552(f)

do H.eq(f(4294967296, p), 4294967298, "direct mixed long long scalar") end
do H.eq(lib.helper_call_cb_j552(), 4294967298, "C mixed long long scalar") end

do
  local msg = "w552\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j552(), 0, "C mixed long long error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed long long NUL length")
  H.eq(e, msg, "mixed long long NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j552(), 4294967298, "C mixed long long recovered")
  f:free()
  H.raises(function () return f(4294967296, p) end, "already freed")
  H.eq(lib.helper_call_cb_j552(), 0, "C mixed long long tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/552_j4_ffi_packed_mixed_long_long_scalar ok")
