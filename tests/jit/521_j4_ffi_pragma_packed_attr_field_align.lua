-- jit/521_j4_ffi_pragma_packed_attr_field_align.lua -- pragma + packed attr.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/521_j4_ffi_pragma_packed_attr_field_align: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/521_j4_ffi_pragma_packed_attr_field_align: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 2)
struct J521P { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed));
struct J521A { char a; int b; } __attribute__((packed));
#pragma pack(pop)
int helper_j521_p_size (void);
int helper_j521_p_off (void);
int helper_j521_p_offc (void);
int helper_j521_p_align (void);
int helper_j521_a_size (void);
int helper_j521_a_off (void);
int helper_j521_a_align (void);
int helper_j521_a_sum (struct J521A);
void helper_set_cb_j521 (int (*)(struct J521A));
int helper_call_cb_j521 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("struct J521P"), lib.helper_j521_p_size(), "P size")
  H.eq(ffi.offsetof("struct J521P", "b"), lib.helper_j521_p_off(), "P b offset")
  H.eq(ffi.offsetof("struct J521P", "c"), lib.helper_j521_p_offc(), "P c offset")
  H.eq(ffi.alignof("struct J521P"), lib.helper_j521_p_align(), "P align")
  H.eq(ffi.sizeof("struct J521P"), 8, "P expected 8")
  H.eq(ffi.offsetof("struct J521P", "b"), 2, "P expected b offset 2")
  H.eq(ffi.alignof("struct J521P"), 2, "P expected align 2")
end

do
  H.eq(ffi.sizeof("struct J521A"), lib.helper_j521_a_size(), "A size")
  H.eq(ffi.offsetof("struct J521A", "b"), lib.helper_j521_a_off(), "A b offset")
  H.eq(ffi.alignof("struct J521A"), lib.helper_j521_a_align(), "A align")
  H.eq(ffi.sizeof("struct J521A"), 5, "A expected 5")
  H.eq(ffi.offsetof("struct J521A", "b"), 1, "A expected b offset 1")
end

do
  local p = ffi.new("struct J521P")
  p.a = 1; p.b = 2; p.c = 3
  H.eq(p.a + p.b + p.c, 6, "P field access")
  local a = ffi.new("struct J521A")
  a.a = 1; a.b = 2
  H.eq(a.a + a.b, 3, "A field access")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J521P)",
                        function () return 1 end)
  H.eq(ok, false, "P callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "P clear callback error")
  local ok2, err2 = pcall(ffi.cast, "int (*)(struct J521P)",
                          function () return 1 end)
  H.eq(ok2, false, "P cast rejected")
  H.check(tostring(err2):find("packed aggregate callback shape is not supported",
                              1, true) ~= nil,
          "P clear cast error")
  local fn = ffi.cast("int (*)(struct J521P)", ffi.C.abs)
  local p = ffi.new("struct J521P")
  local ok3, err3 = pcall(function () return fn(p) end)
  H.eq(ok3, false, "P call rejected")
  H.check(tostring(err3):find("packed aggregate call shape is not supported",
                              1, true) ~= nil,
          "P clear call error")
end

do
  local p = ffi.new("struct J521A")
  p.a = 1; p.b = 2
  H.eq(lib.helper_j521_a_sum(p), 3, "A C call")
  local f = ffi.callback("int (struct J521A)", function (x)
    return x.a + x.b
  end)
  lib.helper_set_cb_j521(f)
  H.eq(lib.helper_call_cb_j521(), 3, "A C callback")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/521_j4_ffi_pragma_packed_attr_field_align ok")
