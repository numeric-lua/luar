-- jit/509_j4_ffi_packed_attr_union_field_align.lua -- union attr packed field align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/509_j4_ffi_packed_attr_union_field_align: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/509_j4_ffi_packed_attr_union_field_align: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J509U { char c; int i __attribute__((aligned(8))); } __attribute__((packed));
int helper_j509_size (void);
int helper_j509_off (void);
int helper_j509_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("union J509U"), lib.helper_j509_size(), "union packed size")
  H.eq(ffi.offsetof("union J509U", "i"), lib.helper_j509_off(), "union packed offset")
  H.eq(ffi.alignof("union J509U"), lib.helper_j509_align(), "union packed align")
  H.eq(ffi.sizeof("union J509U"), 8, "expected 8-byte union")
end

do
  local u = ffi.new("union J509U")
  u.i = 42
  H.eq(u.i, 42, "union packed field access")
end

do
  local ok, err = pcall(ffi.callback, "int (union J509U)",
                        function () return 1 end)
  H.eq(ok, false, "union packed field align callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "union packed callback clear error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(union J509U)",
                        function () return 1 end)
  H.eq(ok, false, "union packed field align cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "union packed cast clear error")
end

do
  local fn = ffi.cast("int (*)(union J509U)", ffi.C.abs)
  local u = ffi.new("union J509U")
  local ok, err = pcall(function () return fn(u) end)
  H.eq(ok, false, "union packed field align call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "union packed call clear error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after union errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/509_j4_ffi_packed_attr_union_field_align ok")
