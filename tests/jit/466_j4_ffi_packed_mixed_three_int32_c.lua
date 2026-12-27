-- jit/466_j4_ffi_packed_mixed_three_int32_c.lua -- scalar+3 packed int32.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/466_j4_ffi_packed_mixed_three_int32_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/466_j4_ffi_packed_mixed_three_int32_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J466P { char c; int i; } __attribute__((packed));
void helper_set_cb_j466 (int (*)(struct J466P, struct J466P, struct J466P, int));
int helper_call_cb_j466 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J466P", {1, 2})
local q2 = ffi.new("struct J466P", {3, 4})
local q3 = ffi.new("struct J466P", {5, 6})
local f
f = ffi.callback("int (struct J466P, struct J466P, struct J466P, int)", function ()
  f:free()
  return 4294967290
end)

do
  lib.helper_set_cb_j466(f)
  H.eq(lib.helper_call_cb_j466(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 4294967290 end)
  H.eq(lib.helper_call_cb_j466(), -6, "recovered scalar+3 packed int32 in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j466(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("int (struct J466P, struct J466P, struct J466P, int)",
                         function () return 2147483648 end)
  lib.helper_set_cb_j466(g)
  H.eq(lib.helper_call_cb_j466(), -2147483648, "replacement scalar+3 packed int32 in C")
  g:free()
  H.eq(lib.helper_call_cb_j466(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/466_j4_ffi_packed_mixed_three_int32_c ok")
