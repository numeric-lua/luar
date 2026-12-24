-- jit/418_j4_ffi_packed_three_bool_c.lua -- 3 packed bool callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/418_j4_ffi_packed_three_bool_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/418_j4_ffi_packed_three_bool_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J418P { char c; int i; } __attribute__((packed));
void helper_set_cb_j418 (int (*)(struct J418P, struct J418P, struct J418P));
int helper_call_cb_j418 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J418P", {1, 2})
local q2 = ffi.new("struct J418P", {3, 4})
local q3 = ffi.new("struct J418P", {5, 6})
local f
f = ffi.callback("_Bool (struct J418P, struct J418P, struct J418P)", function ()
  f:free()
  return true
end)

do
  lib.helper_set_cb_j418(f)
  H.eq(lib.helper_call_cb_j418(), 0, "self-free C call returns false")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return true end)
  H.eq(lib.helper_call_cb_j418(), 1, "recovered 3-packed bool in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  H.eq(lib.helper_call_cb_j418(), 0, "C-held callback tombstone returns false")
  local g = ffi.callback("_Bool (struct J418P, struct J418P, struct J418P)",
                         function () return true end)
  lib.helper_set_cb_j418(g)
  H.eq(lib.helper_call_cb_j418(), 1, "replacement 3-packed bool in C")
  g:free()
  H.eq(lib.helper_call_cb_j418(), 0, "replacement tombstone returns false")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/418_j4_ffi_packed_three_bool_c ok")
