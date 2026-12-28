-- jit/493_j4_ffi_packed_register_truncated.lua -- aligned packed truncation.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/493_j4_ffi_packed_register_truncated: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/493_j4_ffi_packed_register_truncated: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J493A { long long a; char b; } __attribute__((packed));
struct J493B { int a; char b; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback, "int (struct J493A)",
                        function () return 1 end)
  H.eq(ok, false, "truncated 9-byte callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "truncated 9-byte clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J493A)",
                        function () return 1 end)
  H.eq(ok, false, "truncated 9-byte cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "truncated 9-byte clear cast error")
end

do
  local fn = ffi.cast("int (*)(struct J493A)", ffi.C.abs)
  local p = ffi.new("struct J493A", { 40, 2 })
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "truncated 9-byte call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "truncated 9-byte clear call error")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J493B)",
                        function () return 1 end)
  H.eq(ok, false, "truncated 5-byte callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "truncated 5-byte clear callback error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after truncated pack errors")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/493_j4_ffi_packed_register_truncated ok")
