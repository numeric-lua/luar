-- jit/578_j4_ffi_packed_call_multi_scalar_reject.lua -- multi packed scalar ret.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/578_j4_ffi_packed_call_multi_scalar_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/578_j4_ffi_packed_call_multi_scalar_reject: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J578P { char c; int i; } __attribute__((packed));
int helper_j578_sum1 (struct J578P);
int helper_j578_sum5 (struct J578P, struct J578P, struct J578P,
                      struct J578P, struct J578P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.new("struct J578P", { 1, 2 })

do H.eq(lib.helper_j578_sum1(a), 3, "one packed scalar return still works") end

do
  local ok, err = pcall(function () return lib.helper_j578_sum5(a, a, a, a, a) end)
  H.eq(ok, false, "five packed scalar return rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "five packed clear call error")
end

do
  local fn = ffi.cast("int (*)(struct J578P, struct J578P)", lib.helper_j578_sum1)
  local ok, err = pcall(function () return fn(a, a) end)
  H.eq(ok, false, "two packed scalar return cast rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "two packed clear call error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after multi packed call errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/578_j4_ffi_packed_call_multi_scalar_reject ok")
