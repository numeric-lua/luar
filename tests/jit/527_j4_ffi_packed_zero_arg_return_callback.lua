-- jit/527_j4_ffi_packed_zero_arg_return_callback.lua -- zero-arg packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/527_j4_ffi_packed_zero_arg_return_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/527_j4_ffi_packed_zero_arg_return_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J527I { char c; int i; } __attribute__((packed));
void helper_set_cb_j527 (struct J527I (*)(void));
int helper_call_cb_j527 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function ()
    return ffi.new("struct J527I", { 2, 1 })
  end
end

local f = ffi.callback("struct J527I (void)", make())
lib.helper_set_cb_j527(f)

do
  local r = f()
  H.eq(r.c, 2, "direct zero-arg packed return c")
  H.eq(r.i, 1, "direct zero-arg packed return i")
end

do H.eq(lib.helper_call_cb_j527(), 3, "C zero-arg packed return") end

do
  local msg = "v527\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j527(), 0, "C zero-arg packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "zero-arg packed NUL length")
  H.eq(e, msg, "zero-arg packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j527(), 3, "C zero-arg packed recovered")
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j527(), 0, "C zero-arg packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/527_j4_ffi_packed_zero_arg_return_callback ok")
