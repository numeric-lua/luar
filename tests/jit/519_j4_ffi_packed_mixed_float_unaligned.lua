-- jit/519_j4_ffi_packed_mixed_float_unaligned.lua -- unaligned mixed packed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/519_j4_ffi_packed_mixed_float_unaligned: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/519_j4_ffi_packed_mixed_float_unaligned: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J519M { int i; double d; } __attribute__((packed));
int helper_j519_size (void);
int helper_j519_off (void);
int helper_j519_align (void);
double helper_j519_sum (struct J519M);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J519M")
p.i = 1
p.d = 2.5

do
  H.eq(ffi.sizeof("struct J519M"), lib.helper_j519_size(), "unaligned size")
  H.eq(ffi.offsetof("struct J519M", "d"), lib.helper_j519_off(), "unaligned offset")
  H.eq(ffi.alignof("struct J519M"), lib.helper_j519_align(), "unaligned align")
  H.eq(ffi.sizeof("struct J519M"), 12, "expected 12-byte layout")
  H.eq(ffi.offsetof("struct J519M", "d"), 4, "expected d offset 4")
end

do
  H.eq(p.i, 1, "unaligned field i")
  H.eq(p.d, 2.5, "unaligned field d")
end

do
  local ok, err = pcall(function () return lib.helper_j519_sum(p) end)
  H.eq(ok, false, "unaligned mixed C call rejected")
  H.check(tostring(err):find("must be passed by pointer", 1, true) ~= nil,
          "unaligned mixed call pointer hint")
end

do
  local ok, err = pcall(ffi.callback, "double (struct J519M)",
                        function () return 1 end)
  H.eq(ok, false, "unaligned mixed callback rejected")
  H.check(tostring(err):find("must be passed by pointer", 1, true) ~= nil,
          "unaligned mixed callback pointer hint")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after unaligned mixed errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/519_j4_ffi_packed_mixed_float_unaligned ok")
