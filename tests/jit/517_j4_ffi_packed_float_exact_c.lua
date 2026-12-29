-- jit/517_j4_ffi_packed_float_exact_c.lua -- packed exact float struct.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/517_j4_ffi_packed_float_exact_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/517_j4_ffi_packed_float_exact_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J517F { float f; } __attribute__((packed));
float helper_j517_sum (struct J517F);
void helper_set_cb_j517 (float (*)(struct J517F));
float helper_call_cb_j517 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J517F")
p.f = 2.5

do
  H.eq(ffi.sizeof("struct J517F"), 4, "packed float size")
  H.eq(ffi.alignof("struct J517F"), 1, "packed float align")
  H.eq(lib.helper_j517_sum(p), 2.5, "C packed float struct arg")
end

local f = ffi.callback("float (struct J517F)", function (x) return x.f end)
lib.helper_set_cb_j517(f)

do H.eq(f(p), 2.5, "direct packed float callback") end
do H.eq(lib.helper_call_cb_j517(), 2.5, "C packed float callback") end

do
  local msg = "f517\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j517(), 0, "C packed float error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed float NUL length")
  H.eq(e, msg, "packed float NUL kept")
end

do
  f:set(function (x) return x.f end)
  H.eq(lib.helper_call_cb_j517(), 2.5, "C packed float recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j517(), 0, "C packed float tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/517_j4_ffi_packed_float_exact_c ok")
