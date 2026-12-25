-- jit/419_j4_ffi_packed_three_enum_c.lua -- 3 packed enum callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/419_j4_ffi_packed_three_enum_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/419_j4_ffi_packed_three_enum_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J419E { J419_A = 1, J419_B = 2 };
struct J419P { char c; int i; } __attribute__((packed));
void helper_set_cb_j419 (int (*)(struct J419P, struct J419P, struct J419P));
int helper_call_cb_j419 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J419P", {1, 2})
local q2 = ffi.new("struct J419P", {3, 4})
local q3 = ffi.new("struct J419P", {5, 6})
local f
f = ffi.callback("enum J419E (struct J419P, struct J419P, struct J419P)", function ()
  f:free()
  return ffi.cast("enum J419E", 9)
end)

do
  lib.helper_set_cb_j419(f)
  H.eq(lib.helper_call_cb_j419(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return ffi.cast("enum J419E", 9) end)
  H.eq(lib.helper_call_cb_j419(), 9, "recovered 3-packed enum in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  H.eq(lib.helper_call_cb_j419(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("enum J419E (struct J419P, struct J419P, struct J419P)",
                         function () return ffi.cast("enum J419E", 2) end)
  lib.helper_set_cb_j419(g)
  H.eq(lib.helper_call_cb_j419(), 2, "replacement 3-packed enum in C")
  g:free()
  H.eq(lib.helper_call_cb_j419(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/419_j4_ffi_packed_three_enum_c ok")
