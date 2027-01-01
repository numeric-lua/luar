-- jit/571_j4_ffi_packed_mixed_three_packed_return_c.lua -- mixed 3 packed return C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/571_j4_ffi_packed_mixed_three_packed_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/571_j4_ffi_packed_mixed_three_packed_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J571P { char c; int i; } __attribute__((packed));
void helper_set_cb_j571 (struct J571P (*)(int, struct J571P, struct J571P, struct J571P));
int helper_call_cb_j571 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, a, b, c)
    return ffi.new("struct J571P", { a.c + b.c + c.c,
                                     a.i + b.i + c.i + k })
  end
end

local a = ffi.new("struct J571P", { 1, 2 })
local b = ffi.new("struct J571P", { 3, 4 })
local c = ffi.new("struct J571P", { 5, 6 })
local f = ffi.callback(
  "struct J571P (int, struct J571P, struct J571P, struct J571P)", make())
lib.helper_set_cb_j571(f)

do
  local r = f(10, a, b, c)
  H.eq(r.c, 9, "direct mixed three packed return c")
  H.eq(r.i, 22, "direct mixed three packed return i")
end

do H.eq(lib.helper_call_cb_j571(), 31, "C mixed three packed return") end

do
  local msg = "z571\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j571(), 0, "C mixed three packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed three packed return NUL length")
  H.eq(e, msg, "mixed three packed return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j571(), 31, "C mixed three packed recovered")
  f:free()
  H.raises(function () return f(10, a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j571(), 0, "C mixed three packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/571_j4_ffi_packed_mixed_three_packed_return_c ok")
