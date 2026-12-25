-- jit/425_j4_ffi_packed_three_uint32_c.lua -- 3 packed uint32 callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/425_j4_ffi_packed_three_uint32_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/425_j4_ffi_packed_three_uint32_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J425P { char c; int i; } __attribute__((packed));
void helper_set_cb_j425 (unsigned int (*)(struct J425P, struct J425P, struct J425P));
unsigned int helper_call_cb_j425 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J425P", {1, 2})
local q2 = ffi.new("struct J425P", {3, 4})
local q3 = ffi.new("struct J425P", {5, 6})
local f
f = ffi.callback("unsigned int (struct J425P, struct J425P, struct J425P)", function ()
  f:free()
  return 4294967290
end)

do
  lib.helper_set_cb_j425(f)
  H.eq(lib.helper_call_cb_j425(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 4294967290 end)
  H.eq(lib.helper_call_cb_j425(), 4294967290, "recovered 3-packed uint32 in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  H.eq(lib.helper_call_cb_j425(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("unsigned int (struct J425P, struct J425P, struct J425P)",
                         function () return -1 end)
  lib.helper_set_cb_j425(g)
  H.eq(lib.helper_call_cb_j425(), 4294967295, "replacement 3-packed uint32 in C")
  g:free()
  H.eq(lib.helper_call_cb_j425(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/425_j4_ffi_packed_three_uint32_c ok")
