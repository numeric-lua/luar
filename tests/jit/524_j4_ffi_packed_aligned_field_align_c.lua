-- jit/524_j4_ffi_packed_aligned_field_align_c.lua -- packed+aligned with field align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/524_j4_ffi_packed_aligned_field_align_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/524_j4_ffi_packed_aligned_field_align_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J524A { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed, aligned(2)));
int helper_j524_size (void);
int helper_j524_off (void);
int helper_j524_offc (void);
int helper_j524_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("struct J524A"), lib.helper_j524_size(), "packed aligned size")
  H.eq(ffi.offsetof("struct J524A", "b"), lib.helper_j524_off(),
       "packed aligned b offset")
  H.eq(ffi.offsetof("struct J524A", "c"), lib.helper_j524_offc(),
       "packed aligned c offset")
  H.eq(ffi.alignof("struct J524A"), lib.helper_j524_align(), "packed aligned align")
  H.eq(ffi.sizeof("struct J524A"), 16, "expected 16-byte layout")
  H.eq(ffi.offsetof("struct J524A", "b"), 8, "expected b offset 8")
  H.eq(ffi.alignof("struct J524A"), 8, "expected align 8")
end

do
  local p = ffi.new("struct J524A")
  p.a = 1; p.b = 2; p.c = 3
  H.eq(p.a + p.b + p.c, 6, "packed aligned field access")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J524A)",
                        function () return 1 end)
  H.eq(ok, false, "packed aligned field callback rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned field callback pointer hint")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J524A)",
                        function () return 1 end)
  H.eq(ok, false, "packed aligned field cast rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned field cast pointer hint")
end

do
  local fn = ffi.cast("int (*)(struct J524A)", ffi.C.abs)
  local p = ffi.new("struct J524A")
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "packed aligned field call rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned field call pointer hint")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after packed aligned field errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/524_j4_ffi_packed_aligned_field_align_c ok")
