-- jit/525_j4_ffi_packed_union_field_align_natural.lua -- union natural align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/525_j4_ffi_packed_union_field_align_natural: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/525_j4_ffi_packed_union_field_align_natural: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J525U { char c; int i __attribute__((aligned(4))); } __attribute__((packed));
int helper_j525_size (void);
int helper_j525_off (void);
int helper_j525_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("union J525U"), lib.helper_j525_size(), "union natural size")
  H.eq(ffi.offsetof("union J525U", "i"), lib.helper_j525_off(), "union natural off")
  H.eq(ffi.alignof("union J525U"), lib.helper_j525_align(), "union natural align")
  H.eq(ffi.sizeof("union J525U"), 4, "expected 4-byte union")
  H.eq(ffi.alignof("union J525U"), 4, "expected align 4")
end

do
  local u = ffi.new("union J525U")
  u.i = 42
  H.eq(u.i, 42, "union natural field access")
end

do
  local ok, err = pcall(ffi.callback, "int (union J525U)",
                        function () return 1 end)
  H.eq(ok, false, "union natural callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "union natural clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(union J525U)",
                        function () return 1 end)
  H.eq(ok, false, "union natural cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "union natural clear cast error")
end

do
  local fn = ffi.cast("int (*)(union J525U)", ffi.C.abs)
  local u = ffi.new("union J525U")
  local ok, err = pcall(function () return fn(u) end)
  H.eq(ok, false, "union natural call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "union natural clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after union natural errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/525_j4_ffi_packed_union_field_align_natural ok")
