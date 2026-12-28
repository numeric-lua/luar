-- jit/487_j4_ffi_packed_sixteen_byte_boundary.lua -- 16-byte packed boundary.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/487_j4_ffi_packed_sixteen_byte_boundary: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/487_j4_ffi_packed_sixteen_byte_boundary: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J487P16 { long long a; long long b; } __attribute__((packed));
struct J487Q17 { char c; long long a; long long b; } __attribute__((packed));
void helper_set_cb_j487 (long long (*)(struct J487P16));
long long helper_call_cb_j487 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J487P16", { 40, 2 })
local f = ffi.callback("long long (struct J487P16)", function (v)
  return v.a + v.b
end)

do H.eq(f(p), 42, "direct 16-byte packed callback") end
do
  lib.helper_set_cb_j487(f)
  H.eq(lib.helper_call_cb_j487(), 42, "C 16-byte packed callback")
end
f:free()

do
  local ok, err = pcall(ffi.callback, "int (struct J487Q17)",
                        function () return 1 end)
  H.eq(ok, false, "17-byte packed callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "17-byte packed callback clear error")
end

do
  local fn = ffi.cast("int (*)(struct J487Q17)", ffi.C.abs)
  local q = ffi.new("struct J487Q17", { 1, 2, 3 })
  local ok, err = pcall(function () return fn(q) end)
  H.eq(ok, false, "17-byte packed call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "17-byte packed call clear error")
end

do
  local g = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(g(1), 2, "valid callback after boundary errors")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/487_j4_ffi_packed_sixteen_byte_boundary ok")
