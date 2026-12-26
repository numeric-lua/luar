-- jit/461_j4_ffi_packed_mixed_three_uint64_c.lua -- scalar+3 packed uint64.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/461_j4_ffi_packed_mixed_three_uint64_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/461_j4_ffi_packed_mixed_three_uint64_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J461P { char c; int i; } __attribute__((packed));
void helper_set_cb_j461 (unsigned long long (*)(struct J461P, struct J461P, struct J461P, int));
unsigned long long helper_call_cb_j461 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J461P", {1, 2})
local q2 = ffi.new("struct J461P", {3, 4})
local q3 = ffi.new("struct J461P", {5, 6})
local f
f = ffi.callback("unsigned long long (struct J461P, struct J461P, struct J461P, int)", function ()
  f:free()
  return 10000000000
end)

do
  lib.helper_set_cb_j461(f)
  H.eq(lib.helper_call_cb_j461(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 10000000000 end)
  H.eq(lib.helper_call_cb_j461(), 10000000000, "recovered scalar+3 packed uint64 in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j461(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("unsigned long long (struct J461P, struct J461P, struct J461P, int)",
                         function () return 9000000000 end)
  lib.helper_set_cb_j461(g)
  H.eq(lib.helper_call_cb_j461(), 9000000000, "replacement scalar+3 packed uint64 in C")
  g:free()
  H.eq(lib.helper_call_cb_j461(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/461_j4_ffi_packed_mixed_three_uint64_c ok")
