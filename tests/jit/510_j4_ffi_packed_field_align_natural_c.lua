-- jit/510_j4_ffi_packed_field_align_natural_c.lua -- field aligned matches natural.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/510_j4_ffi_packed_field_align_natural_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/510_j4_ffi_packed_field_align_natural_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J510A { char a; int b __attribute__((aligned(4))); char c; } __attribute__((packed));
int helper_j510_size (void);
int helper_j510_off (void);
int helper_j510_align (void);
int helper_j510_sum (struct J510A);
void helper_set_cb_j510 (int (*)(struct J510A));
int helper_call_cb_j510 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J510A")
p.a = 1
p.b = 2
p.c = 3

do
  H.eq(ffi.sizeof("struct J510A"), lib.helper_j510_size(), "natural aligned size")
  H.eq(ffi.offsetof("struct J510A", "b"), lib.helper_j510_off(),
       "natural aligned offset")
  H.eq(ffi.alignof("struct J510A"), lib.helper_j510_align(),
       "natural aligned align")
  H.eq(ffi.sizeof("struct J510A"), 12, "expected 12-byte layout")
  H.eq(ffi.offsetof("struct J510A", "b"), 4, "expected offset 4")
end

do H.eq(lib.helper_j510_sum(p), 6, "C natural aligned packed arg") end

local f = ffi.callback("int (struct J510A)", function (x)
  return x.a + x.b + x.c
end)
lib.helper_set_cb_j510(f)

do H.eq(f(p), 6, "direct natural aligned packed callback") end
do H.eq(lib.helper_call_cb_j510(), 6, "C natural aligned packed callback") end

do
  local msg = "y510\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j510(), 0, "C natural aligned packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "natural aligned packed NUL length")
  H.eq(e, msg, "natural aligned packed NUL kept")
end

do
  f:set(function (x) return x.a + x.b + x.c end)
  H.eq(lib.helper_call_cb_j510(), 6, "C natural aligned packed recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j510(), 0, "C natural aligned packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/510_j4_ffi_packed_field_align_natural_c ok")
