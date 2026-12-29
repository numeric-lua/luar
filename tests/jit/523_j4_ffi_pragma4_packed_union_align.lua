-- jit/523_j4_ffi_pragma4_packed_union_align.lua -- pragma4 packed union align.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/523_j4_ffi_pragma4_packed_union_align: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/523_j4_ffi_pragma4_packed_union_align: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 4)
union J523U { char c; int i __attribute__((aligned(8))); } __attribute__((packed));
#pragma pack(pop)
int helper_j523_size (void);
int helper_j523_off (void);
int helper_j523_align (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("union J523U"), lib.helper_j523_size(), "pragma4 union size")
  H.eq(ffi.offsetof("union J523U", "i"), lib.helper_j523_off(), "pragma4 union off")
  H.eq(ffi.alignof("union J523U"), lib.helper_j523_align(), "pragma4 union align")
  H.eq(ffi.sizeof("union J523U"), 4, "expected 4-byte union")
  H.eq(ffi.alignof("union J523U"), 4, "expected align 4")
end

do
  local u = ffi.new("union J523U")
  u.i = 42
  H.eq(u.i, 42, "pragma4 union field access")
end

do
  local ok, err = pcall(ffi.callback, "int (union J523U)",
                        function () return 1 end)
  H.eq(ok, false, "pragma4 union callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma4 union clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(union J523U)",
                        function () return 1 end)
  H.eq(ok, false, "pragma4 union cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma4 union clear cast error")
end

do
  local fn = ffi.cast("int (*)(union J523U)", ffi.C.abs)
  local u = ffi.new("union J523U")
  local ok, err = pcall(function () return fn(u) end)
  H.eq(ok, false, "pragma4 union call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "pragma4 union clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after pragma4 union errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/523_j4_ffi_pragma4_packed_union_align ok")
