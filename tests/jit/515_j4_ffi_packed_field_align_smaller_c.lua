-- jit/515_j4_ffi_packed_field_align_smaller_c.lua -- field aligned smaller.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/515_j4_ffi_packed_field_align_smaller_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/515_j4_ffi_packed_field_align_smaller_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J515P { char a; int b __attribute__((aligned(2))); char c; } __attribute__((packed));
int helper_j515_size (void);
int helper_j515_off (void);
int helper_j515_align (void);
int helper_j515_sum (struct J515P);
void helper_set_cb_j515 (int (*)(struct J515P));
int helper_call_cb_j515 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J515P")
p.a = 1
p.b = 2
p.c = 3

do
  H.eq(ffi.sizeof("struct J515P"), lib.helper_j515_size(), "smaller align size")
  H.eq(ffi.offsetof("struct J515P", "b"), lib.helper_j515_off(),
       "smaller align offset")
  H.eq(ffi.alignof("struct J515P"), lib.helper_j515_align(),
       "smaller align align")
end

do H.eq(lib.helper_j515_sum(p), 6, "C smaller aligned packed arg") end

local f = ffi.callback("int (struct J515P)", function (x)
  return x.a + x.b + x.c
end)
lib.helper_set_cb_j515(f)

do H.eq(f(p), 6, "direct smaller aligned packed callback") end
do H.eq(lib.helper_call_cb_j515(), 6, "C smaller aligned packed callback") end

do
  local msg = "z515\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j515(), 0, "C smaller aligned packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "smaller aligned packed NUL length")
  H.eq(e, msg, "smaller aligned packed NUL kept")
end

do
  f:set(function (x) return x.a + x.b + x.c end)
  H.eq(lib.helper_call_cb_j515(), 6, "C smaller aligned packed recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j515(), 0, "C smaller aligned packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/515_j4_ffi_packed_field_align_smaller_c ok")
