-- jit/565_j4_ffi_packed_mixed_float_two_packed.lua -- float + two packed args.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/565_j4_ffi_packed_mixed_float_two_packed: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/565_j4_ffi_packed_mixed_float_two_packed: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J565P { char c; int i; } __attribute__((packed));
void helper_set_cb_j565 (int (*)(float, struct J565P, struct J565P));
int helper_call_cb_j565 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (d, a, b)
    return d * 2 + a.c + a.i + b.c + b.i
  end
end

local a = ffi.new("struct J565P", { 1, 2 })
local b = ffi.new("struct J565P", { 3, 4 })
local f = ffi.callback("int (float, struct J565P, struct J565P)", make())
lib.helper_set_cb_j565(f)

do H.eq(f(3.5, a, b), 17, "direct mixed float two packed") end
do H.eq(lib.helper_call_cb_j565(), 17, "C mixed float two packed") end

do
  local msg = "q565\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j565(), 0, "C mixed float two packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed float two packed NUL length")
  H.eq(e, msg, "mixed float two packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j565(), 17, "C mixed float two packed recovered")
  f:free()
  H.raises(function () return f(3.5, a, b) end, "already freed")
  H.eq(lib.helper_call_cb_j565(), 0, "C mixed float two packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/565_j4_ffi_packed_mixed_float_two_packed ok")
