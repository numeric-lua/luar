-- jit/562_j4_ffi_packed_mixed_long_long_return.lua -- 64-bit mixed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/562_j4_ffi_packed_mixed_long_long_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/562_j4_ffi_packed_mixed_long_long_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J562P { char c; int i; } __attribute__((packed));
void helper_set_cb_j562 (long long (*)(int, struct J562P));
long long helper_call_cb_j562 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return 4294967296 + k + p.i
  end
end

local p = ffi.new("struct J562P", { 1, 2 })
local f = ffi.callback("long long (int, struct J562P)", make())
lib.helper_set_cb_j562(f)

do H.eq(f(0, p), 4294967298, "direct mixed long long return") end
do H.eq(lib.helper_call_cb_j562(), 4294967298, "C mixed long long return") end

do
  local msg = "v562\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j562(), 0, "C mixed long long error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed long long return NUL length")
  H.eq(e, msg, "mixed long long return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j562(), 4294967298, "C mixed long long recovered")
  f:free()
  H.raises(function () return f(0, p) end, "already freed")
  H.eq(lib.helper_call_cb_j562(), 0, "C mixed long long tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/562_j4_ffi_packed_mixed_long_long_return ok")
