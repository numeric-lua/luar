-- jit/545_j4_ffi_packed_three_args_double_return.lua -- three packed double.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/545_j4_ffi_packed_three_args_double_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/545_j4_ffi_packed_three_args_double_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J545P { char c; int i; } __attribute__((packed));
void helper_set_cb_j545 (double (*)(struct J545P, struct J545P, struct J545P));
double helper_call_cb_j545 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b, c)
    return a.i + b.i + c.i + 0.5
  end
end

local a = ffi.new("struct J545P", { 1, 2 })
local b = ffi.new("struct J545P", { 3, 4 })
local c = ffi.new("struct J545P", { 5, 6 })
local f = ffi.callback("double (struct J545P, struct J545P, struct J545P)", make())
lib.helper_set_cb_j545(f)

do H.eq(f(a, b, c), 12.5, "direct three packed double return") end
do H.eq(lib.helper_call_cb_j545(), 12.5, "C three packed double return") end

do
  local msg = "w545\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j545(), 0, "C three packed double error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "three packed double NUL length")
  H.eq(e, msg, "three packed double NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j545(), 12.5, "C three packed double recovered")
  f:free()
  H.raises(function () return f(a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j545(), 0, "C three packed double tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/545_j4_ffi_packed_three_args_double_return ok")
