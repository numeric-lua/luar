-- jit/514_j4_ffi_packed_attr_syntax_forms.lua -- packed attribute syntax forms.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/514_j4_ffi_packed_attr_syntax_forms: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/514_j4_ffi_packed_attr_syntax_forms: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J514A { char a; int b __attribute__((aligned(8))); } __attribute__((packed));
struct __attribute__((packed)) J514B { char a; int b __attribute__((aligned(8))); };
typedef struct __attribute__((packed)) { char a; int b __attribute__((aligned(8))); } J514C;
int helper_j514_size (void);
int helper_j514_off (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local total_size = ffi.sizeof("struct J514A") + ffi.sizeof("struct J514B") +
                     ffi.sizeof("J514C")
  local total_off = ffi.offsetof("struct J514A", "b") +
                    ffi.offsetof("struct J514B", "b") +
                    ffi.offsetof("J514C", "b")
  H.eq(total_size, lib.helper_j514_size(), "three syntax forms size")
  H.eq(total_off, lib.helper_j514_off(), "three syntax forms offset")
  H.eq(total_size, 48, "three 16-byte structs")
  H.eq(total_off, 24, "three offset-8 fields")
end

do
  local a = ffi.new("struct J514A")
  local b = ffi.new("struct J514B")
  local c = ffi.new("J514C")
  a.a = 1; a.b = 2
  b.a = 3; b.b = 4
  c.a = 5; c.b = 6
  H.eq(a.b + b.b + c.b, 12, "syntax forms field access")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J514B)",
                        function () return 1 end)
  H.eq(ok, false, "syntax form callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "syntax form clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(J514C)",
                        function () return 1 end)
  H.eq(ok, false, "syntax form cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "syntax form clear cast error")
  local fn = ffi.cast("int (*)(struct J514A)", ffi.C.abs)
  local a = ffi.new("struct J514A")
  local ok2, err2 = pcall(function () return fn(a) end)
  H.eq(ok2, false, "syntax form call rejected")
  H.check(tostring(err2):find("packed aggregate call shape is not supported",
                              1, true) ~= nil,
          "syntax form clear call error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after syntax form errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/514_j4_ffi_packed_attr_syntax_forms ok")
