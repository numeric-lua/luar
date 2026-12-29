-- jit/526_j4_ffi_pragma2_field_align_c.lua -- pragma2 field aligned override.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/526_j4_ffi_pragma2_field_align_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/526_j4_ffi_pragma2_field_align_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 2)
struct J526P { char a; int b __attribute__((aligned(8))); char c; };
#pragma pack(pop)
int helper_j526_size (void);
int helper_j526_off (void);
int helper_j526_offc (void);
int helper_j526_align (void);
int helper_j526_sum (struct J526P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J526P")
p.a = 1
p.b = 2
p.c = 3

do
  H.eq(ffi.sizeof("struct J526P"), lib.helper_j526_size(), "pragma2 size")
  H.eq(ffi.offsetof("struct J526P", "b"), lib.helper_j526_off(), "pragma2 b offset")
  H.eq(ffi.offsetof("struct J526P", "c"), lib.helper_j526_offc(), "pragma2 c offset")
  H.eq(ffi.alignof("struct J526P"), lib.helper_j526_align(), "pragma2 align")
  H.eq(ffi.sizeof("struct J526P"), 8, "expected 8-byte layout")
  H.eq(ffi.offsetof("struct J526P", "b"), 2, "expected b offset 2")
  H.eq(ffi.alignof("struct J526P"), 2, "expected align 2")
end

do H.eq(p.a + p.b + p.c, 6, "pragma2 field access") end

do
  local ok, err = pcall(ffi.callback, "int (struct J526P)",
                        function () return 1 end)
  H.eq(ok, false, "pragma2 callback rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "pragma2 callback pointer hint")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J526P)",
                        function () return 1 end)
  H.eq(ok, false, "pragma2 cast rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "pragma2 cast pointer hint")
end

do
  local ok, err = pcall(function () return lib.helper_j526_sum(p) end)
  H.eq(ok, false, "pragma2 C call rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "pragma2 call pointer hint")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after pragma2 errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/526_j4_ffi_pragma2_field_align_c ok")
