-- jit/522_j4_ffi_pragma4_packed_field_align_natural.lua -- pragma4 natural.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/522_j4_ffi_pragma4_packed_field_align_natural: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/522_j4_ffi_pragma4_packed_field_align_natural: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 4)
struct J522P { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed));
#pragma pack(pop)
int helper_j522_size (void);
int helper_j522_off (void);
int helper_j522_offc (void);
int helper_j522_align (void);
int helper_j522_sum (struct J522P);
void helper_set_cb_j522 (int (*)(struct J522P));
int helper_call_cb_j522 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J522P")
p.a = 1
p.b = 2
p.c = 3

do
  H.eq(ffi.sizeof("struct J522P"), lib.helper_j522_size(), "pragma4 size")
  H.eq(ffi.offsetof("struct J522P", "b"), lib.helper_j522_off(), "pragma4 b offset")
  H.eq(ffi.offsetof("struct J522P", "c"), lib.helper_j522_offc(), "pragma4 c offset")
  H.eq(ffi.alignof("struct J522P"), lib.helper_j522_align(), "pragma4 align")
  H.eq(ffi.sizeof("struct J522P"), 12, "expected 12-byte layout")
  H.eq(ffi.offsetof("struct J522P", "b"), 4, "expected b offset 4")
  H.eq(ffi.alignof("struct J522P"), 4, "expected align 4")
end

do H.eq(lib.helper_j522_sum(p), 6, "C pragma4 packed arg") end

local f = ffi.callback("int (struct J522P)", function (x)
  return x.a + x.b + x.c
end)
lib.helper_set_cb_j522(f)

do H.eq(f(p), 6, "direct pragma4 packed callback") end
do H.eq(lib.helper_call_cb_j522(), 6, "C pragma4 packed callback") end

do
  local msg = "q522\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j522(), 0, "C pragma4 packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pragma4 packed NUL length")
  H.eq(e, msg, "pragma4 packed NUL kept")
end

do
  f:set(function (x) return x.a + x.b + x.c end)
  H.eq(lib.helper_call_cb_j522(), 6, "C pragma4 packed recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j522(), 0, "C pragma4 packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/522_j4_ffi_pragma4_packed_field_align_natural ok")
