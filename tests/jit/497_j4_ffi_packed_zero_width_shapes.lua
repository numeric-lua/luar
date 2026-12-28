-- jit/497_j4_ffi_packed_zero_width_shapes.lua -- packed zero-width shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/497_j4_ffi_packed_zero_width_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/497_j4_ffi_packed_zero_width_shapes: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J497Z { char a; long long : 0; char b; } __attribute__((packed));
int helper_j497_sum (struct J497Z);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J497Z", { 1, 2 })
do H.eq(ffi.sizeof("struct J497Z"), 9, "zero-width packed size") end
do H.eq(ffi.offsetof("struct J497Z", "b"), 8, "zero-width packed b offset") end

do
  local ok, err = pcall(ffi.callback, "int (struct J497Z)",
                        function () return 1 end)
  H.eq(ok, false, "zero-width packed callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "zero-width packed clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J497Z)",
                        function () return 1 end)
  H.eq(ok, false, "zero-width packed cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "zero-width packed clear cast error")
end

do
  local ok, err = pcall(function () return lib.helper_j497_sum(p) end)
  H.eq(ok, false, "zero-width packed call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "zero-width packed clear call error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after zero-width errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/497_j4_ffi_packed_zero_width_shapes ok")
