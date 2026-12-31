-- jit/559_j4_ffi_packed_two_args_float_return.lua -- two packed float return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/559_j4_ffi_packed_two_args_float_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/559_j4_ffi_packed_two_args_float_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J559P { char c; int i; } __attribute__((packed));
void helper_set_cb_j559 (float (*)(struct J559P, struct J559P));
float helper_call_cb_j559 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b)
    return a.i + b.i + 0.5
  end
end

local a = ffi.new("struct J559P", { 1, 2 })
local b = ffi.new("struct J559P", { 3, 4 })
local f = ffi.callback("float (struct J559P, struct J559P)", make())
lib.helper_set_cb_j559(f)

do H.eq(f(a, b), 6.5, "direct two packed float return") end
do H.eq(lib.helper_call_cb_j559(), 6.5, "C two packed float return") end

do
  local msg = "r559\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j559(), 0, "C two packed float error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "two packed float NUL length")
  H.eq(e, msg, "two packed float NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j559(), 6.5, "C two packed float recovered")
  f:free()
  H.raises(function () return f(a, b) end, "already freed")
  H.eq(lib.helper_call_cb_j559(), 0, "C two packed float tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/559_j4_ffi_packed_two_args_float_return ok")
