-- jit/454_j4_ffi_packed_mixed_three_double_c.lua -- scalar+3 packed double.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/454_j4_ffi_packed_mixed_three_double_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/454_j4_ffi_packed_mixed_three_double_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J454P { char c; int i; } __attribute__((packed));
void helper_set_cb_j454 (double (*)(struct J454P, struct J454P, struct J454P, int));
double helper_call_cb_j454 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J454P", {1, 2})
local q2 = ffi.new("struct J454P", {3, 4})
local q3 = ffi.new("struct J454P", {5, 6})
local f
f = ffi.callback("double (struct J454P, struct J454P, struct J454P, int)",
                 function (a, b, c, k)
  f:free()
  return a.c + b.i + c.c + k + 0.5
end)

do
  H.eq(f(q1, q2, q3, 7), 0, "direct self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  lib.helper_set_cb_j454(f)
  H.eq(lib.helper_call_cb_j454(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "C self-free rejected while active")
end

do
  f:set(function (a, b, c, k) return a.c + b.i + c.c + k + 0.5 end)
  H.eq(lib.helper_call_cb_j454(), 17.5, "recovered scalar+3 packed double in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j454(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("double (struct J454P, struct J454P, struct J454P, int)",
                         function () return 3.5 end)
  lib.helper_set_cb_j454(g)
  H.eq(lib.helper_call_cb_j454(), 3.5, "replacement scalar+3 packed double in C")
  g:free()
  H.eq(lib.helper_call_cb_j454(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/454_j4_ffi_packed_mixed_three_double_c ok")
