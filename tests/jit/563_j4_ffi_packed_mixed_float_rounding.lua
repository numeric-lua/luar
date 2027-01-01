-- jit/563_j4_ffi_packed_mixed_float_rounding.lua -- mixed float rounding.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/563_j4_ffi_packed_mixed_float_rounding: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/563_j4_ffi_packed_mixed_float_rounding: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J563P { char c; int i; } __attribute__((packed));
void helper_set_cb_j563 (float (*)(int, struct J563P));
float helper_call_cb_j563 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    if k == 0 then return 16777217 end
    return 0.5
  end
end

local p = ffi.new("struct J563P", { 1, 2 })
local f = ffi.callback("float (int, struct J563P)", make())
lib.helper_set_cb_j563(f)

do
  H.eq(f(0, p), 16777216, "direct mixed float rounding")
  H.eq(f(1, p), 0.5, "direct mixed float exact")
end

do
  H.eq(lib.helper_call_cb_j563(0), 16777216, "C mixed float rounding")
  H.eq(lib.helper_call_cb_j563(1), 0.5, "C mixed float exact")
end

do
  local msg = "t563\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j563(0), 0, "C mixed float error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed float NUL length")
  H.eq(e, msg, "mixed float NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j563(0), 16777216, "C mixed float recovered")
  f:free()
  H.raises(function () return f(0, p) end, "already freed")
  H.eq(lib.helper_call_cb_j563(0), 0, "C mixed float tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/563_j4_ffi_packed_mixed_float_rounding ok")
