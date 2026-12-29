-- jit/516_j4_ffi_packed_double_exact_c.lua -- packed exact double struct.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/516_j4_ffi_packed_double_exact_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/516_j4_ffi_packed_double_exact_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J516D { double d; } __attribute__((packed));
double helper_j516_sum (struct J516D);
void helper_set_cb_j516 (double (*)(struct J516D));
double helper_call_cb_j516 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J516D")
p.d = 2.5

do
  H.eq(ffi.sizeof("struct J516D"), 8, "packed double size")
  H.eq(ffi.alignof("struct J516D"), 1, "packed double align")
  H.eq(lib.helper_j516_sum(p), 2.5, "C packed double struct arg")
end

local f = ffi.callback("double (struct J516D)", function (x) return x.d end)
lib.helper_set_cb_j516(f)

do H.eq(f(p), 2.5, "direct packed double callback") end
do H.eq(lib.helper_call_cb_j516(), 2.5, "C packed double callback") end

do
  local msg = "d516\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j516(), 0, "C packed double error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed double NUL length")
  H.eq(e, msg, "packed double NUL kept")
end

do
  f:set(function (x) return x.d end)
  H.eq(lib.helper_call_cb_j516(), 2.5, "C packed double recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j516(), 0, "C packed double tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/516_j4_ffi_packed_double_exact_c ok")
