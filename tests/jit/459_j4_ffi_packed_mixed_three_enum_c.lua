-- jit/459_j4_ffi_packed_mixed_three_enum_c.lua -- scalar+3 packed enum.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/459_j4_ffi_packed_mixed_three_enum_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/459_j4_ffi_packed_mixed_three_enum_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J459E { J459_A = 1, J459_B = 2 };
struct J459P { char c; int i; } __attribute__((packed));
void helper_set_cb_j459 (int (*)(struct J459P, struct J459P, struct J459P, int));
int helper_call_cb_j459 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J459P", {1, 2})
local q2 = ffi.new("struct J459P", {3, 4})
local q3 = ffi.new("struct J459P", {5, 6})
local f
f = ffi.callback("enum J459E (struct J459P, struct J459P, struct J459P, int)", function ()
  f:free()
  return ffi.cast("enum J459E", 9)
end)

do
  lib.helper_set_cb_j459(f)
  H.eq(lib.helper_call_cb_j459(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return ffi.cast("enum J459E", 9) end)
  H.eq(lib.helper_call_cb_j459(), 9, "recovered scalar+3 packed enum in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j459(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("enum J459E (struct J459P, struct J459P, struct J459P, int)",
                         function () return ffi.cast("enum J459E", 2) end)
  lib.helper_set_cb_j459(g)
  H.eq(lib.helper_call_cb_j459(), 2, "replacement scalar+3 packed enum in C")
  g:free()
  H.eq(lib.helper_call_cb_j459(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/459_j4_ffi_packed_mixed_three_enum_c ok")
