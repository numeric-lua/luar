-- jit/430_j4_ffi_packed_three_int64_errno_c.lua -- 3 packed int64 errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/430_j4_ffi_packed_three_int64_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/430_j4_ffi_packed_three_int64_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J430P { char c; int i; } __attribute__((packed));
int helper_cb_j430 (long long (*)(struct J430P, struct J430P, struct J430P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J430P", {1, 2})
local q2 = ffi.new("struct J430P", {3, 4})
local q3 = ffi.new("struct J430P", {5, 6})
local f = ffi.callback("long long (struct J430P, struct J430P, struct J430P)", function ()
  ffi.errno(1710)
  return 10000000000
end)

do H.eq(lib.helper_cb_j430(f), 1710, "errno from 3-packed int64 callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(2820)
    error("e430")
  end)
  H.eq(lib.helper_cb_j430(f), 2820, "errno retained on 3-packed int64 error")
  H.check(ffi.callback_error():find("e430", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("long long (struct J430P, struct J430P, struct J430P)", function ()
    ffi.errno(3930)
    return -10000000000
  end)
  H.eq(lib.helper_cb_j430(g), 3930, "new 3-packed int64 errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/430_j4_ffi_packed_three_int64_errno_c ok")
