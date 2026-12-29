-- jit/513_j4_ffi_pragma_pack_union_field_align.lua -- pragma pack union field align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/513_j4_ffi_pragma_pack_union_field_align: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/513_j4_ffi_pragma_pack_union_field_align: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 1)
union J513U { char c; int i __attribute__((aligned(4))); };
#pragma pack(pop)
int helper_j513_size (void);
int helper_j513_off (void);
int helper_j513_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("union J513U"), lib.helper_j513_size(), "pragma union size")
  H.eq(ffi.offsetof("union J513U", "i"), lib.helper_j513_off(), "pragma union offset")
  H.eq(ffi.alignof("union J513U"), lib.helper_j513_align(), "pragma union align")
  H.eq(ffi.sizeof("union J513U"), 4, "expected 4-byte union")
  H.eq(ffi.alignof("union J513U"), 1, "expected 1-byte union align")
end

do
  local u = ffi.new("union J513U")
  u.i = 42
  H.eq(u.i, 42, "pragma union field access")
end

do
  local ok, err = pcall(ffi.callback, "int (union J513U)",
                        function () return 1 end)
  H.eq(ok, false, "pragma union callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma union clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(union J513U)",
                        function () return 1 end)
  H.eq(ok, false, "pragma union cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma union clear cast error")
end

do
  local fn = ffi.cast("int (*)(union J513U)", ffi.C.abs)
  local u = ffi.new("union J513U")
  local ok, err = pcall(function () return fn(u) end)
  H.eq(ok, false, "pragma union call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "pragma union clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after pragma union errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/513_j4_ffi_pragma_pack_union_field_align ok")
