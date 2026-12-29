-- jit/518_j4_ffi_packed_mixed_float_exact_c.lua -- packed mixed int/double struct.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/518_j4_ffi_packed_mixed_float_exact_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/518_j4_ffi_packed_mixed_float_exact_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J518M { int i; char pad[4]; double d; } __attribute__((packed));
double helper_j518_sum (struct J518M);
void helper_set_cb_j518 (double (*)(struct J518M));
double helper_call_cb_j518 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J518M")
p.i = 1
p.d = 2.5

do
  H.eq(ffi.sizeof("struct J518M"), 16, "packed mixed size")
  H.eq(ffi.alignof("struct J518M"), 1, "packed mixed align")
  H.eq(ffi.offsetof("struct J518M", "d"), 8, "packed mixed d offset")
  H.eq(lib.helper_j518_sum(p), 3.5, "C packed mixed struct arg")
end

local f = ffi.callback("double (struct J518M)", function (x) return x.i + x.d end)
lib.helper_set_cb_j518(f)

do H.eq(f(p), 3.5, "direct packed mixed callback") end
do H.eq(lib.helper_call_cb_j518(), 3.5, "C packed mixed callback") end

do
  local msg = "m518\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j518(), 0, "C packed mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed mixed NUL length")
  H.eq(e, msg, "packed mixed NUL kept")
end

do
  f:set(function (x) return x.i + x.d end)
  H.eq(lib.helper_call_cb_j518(), 3.5, "C packed mixed recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j518(), 0, "C packed mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/518_j4_ffi_packed_mixed_float_exact_c ok")
