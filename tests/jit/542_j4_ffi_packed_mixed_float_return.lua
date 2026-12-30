-- jit/542_j4_ffi_packed_mixed_float_return.lua -- mixed float return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/542_j4_ffi_packed_mixed_float_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/542_j4_ffi_packed_mixed_float_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J542P { char c; int i; } __attribute__((packed));
void helper_set_cb_j542 (float (*)(int, struct J542P));
float helper_call_cb_j542 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return k + p.i + 0.5
  end
end

local p = ffi.new("struct J542P", { 1, 2 })
local f = ffi.callback("float (int, struct J542P)", make())
lib.helper_set_cb_j542(f)

do H.eq(f(10, p), 12.5, "direct mixed float return") end
do H.eq(lib.helper_call_cb_j542(), 12.5, "C mixed float return") end

do
  local msg = "l542\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j542(), 0, "C mixed float error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed float NUL length")
  H.eq(e, msg, "mixed float NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j542(), 12.5, "C mixed float recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j542(), 0, "C mixed float tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/542_j4_ffi_packed_mixed_float_return ok")
