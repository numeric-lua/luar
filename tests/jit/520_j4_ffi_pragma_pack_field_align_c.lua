-- jit/520_j4_ffi_pragma_pack_field_align_c.lua -- pragma pack caps field align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/520_j4_ffi_pragma_pack_field_align_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/520_j4_ffi_pragma_pack_field_align_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 1)
struct J520P { char a; int b __attribute__((aligned(4))); char c; };
#pragma pack(pop)
int helper_j520_size (void);
int helper_j520_off (void);
int helper_j520_align (void);
int helper_j520_sum (struct J520P);
void helper_set_cb_j520 (int (*)(struct J520P));
int helper_call_cb_j520 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J520P")
p.a = 1
p.b = 2
p.c = 3

do
  H.eq(ffi.sizeof("struct J520P"), lib.helper_j520_size(), "pragma field size")
  H.eq(ffi.offsetof("struct J520P", "b"), lib.helper_j520_off(),
       "pragma field offset")
  H.eq(ffi.alignof("struct J520P"), lib.helper_j520_align(), "pragma field align")
  H.eq(ffi.sizeof("struct J520P"), 6, "expected 6-byte layout")
  H.eq(ffi.offsetof("struct J520P", "b"), 1, "expected offset 1")
end

do H.eq(lib.helper_j520_sum(p), 6, "C pragma field packed arg") end

local f = ffi.callback("int (struct J520P)", function (x)
  return x.a + x.b + x.c
end)
lib.helper_set_cb_j520(f)

do H.eq(f(p), 6, "direct pragma field packed callback") end
do H.eq(lib.helper_call_cb_j520(), 6, "C pragma field packed callback") end

do
  local msg = "p520\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j520(), 0, "C pragma field packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pragma field packed NUL length")
  H.eq(e, msg, "pragma field packed NUL kept")
end

do
  f:set(function (x) return x.a + x.b + x.c end)
  H.eq(lib.helper_call_cb_j520(), 6, "C pragma field packed recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j520(), 0, "C pragma field packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/520_j4_ffi_pragma_pack_field_align_c ok")
