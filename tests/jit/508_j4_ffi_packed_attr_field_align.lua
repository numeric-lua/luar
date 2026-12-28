-- jit/508_j4_ffi_packed_attr_field_align.lua -- packed attribute vs field align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/508_j4_ffi_packed_attr_field_align: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/508_j4_ffi_packed_attr_field_align: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J508P { char a; int b __attribute__((aligned(8))); } __attribute__((packed));
int helper_j508_size (void);
int helper_j508_off (void);
int helper_j508_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("struct J508P"), lib.helper_j508_size(), "field aligned packed size")
  H.eq(ffi.offsetof("struct J508P", "b"), lib.helper_j508_off(),
       "field aligned packed offset")
  H.eq(ffi.alignof("struct J508P"), lib.helper_j508_align(),
       "field aligned packed align")
  H.eq(ffi.sizeof("struct J508P"), 16, "expected 16-byte layout")
  H.eq(ffi.offsetof("struct J508P", "b"), 8, "expected field offset 8")
end

do
  local p = ffi.new("struct J508P")
  p.a = 1
  p.b = 2
  H.eq(p.a, 1, "field aligned packed a")
  H.eq(p.b, 2, "field aligned packed b")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J508P)",
                        function () return 1 end)
  H.eq(ok, false, "field aligned packed callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "field aligned packed clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J508P)",
                        function () return 1 end)
  H.eq(ok, false, "field aligned packed cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "field aligned packed clear cast error")
end

do
  local fn = ffi.cast("int (*)(struct J508P)", ffi.C.abs)
  local p = ffi.new("struct J508P")
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "field aligned packed call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "field aligned packed clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after field aligned errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/508_j4_ffi_packed_attr_field_align ok")
