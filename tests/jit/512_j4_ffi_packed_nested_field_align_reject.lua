-- jit/512_j4_ffi_packed_nested_field_align_reject.lua -- nested unsupported.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/512_j4_ffi_packed_nested_field_align_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/512_j4_ffi_packed_nested_field_align_reject: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J512I { char a; int b __attribute__((aligned(8))); } __attribute__((packed));
struct J512O { struct J512I nested; } __attribute__((packed));
int helper_j512_size (void);
int helper_j512_align (void);
int helper_j512_off (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J512O")
p.nested.a = 1
p.nested.b = 2

do
  H.eq(ffi.sizeof("struct J512O"), lib.helper_j512_size(), "outer size")
  H.eq(ffi.alignof("struct J512O"), lib.helper_j512_align(), "outer align")
  H.eq(ffi.offsetof("struct J512O", "nested"), lib.helper_j512_off(), "outer offset")
end

do
  H.eq(p.nested.a, 1, "nested field a access")
  H.eq(p.nested.b, 2, "nested field b access")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J512O)",
                        function () return 1 end)
  H.eq(ok, false, "nested unsupported callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "nested unsupported clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J512O)",
                        function () return 1 end)
  H.eq(ok, false, "nested unsupported cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "nested unsupported clear cast error")
end

do
  local fn = ffi.cast("int (*)(struct J512O)", ffi.C.abs)
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "nested unsupported call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "nested unsupported clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after nested errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/512_j4_ffi_packed_nested_field_align_reject ok")
