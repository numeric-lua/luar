-- jit/409_j4_ffi_packed_three_int_c.lua -- three packed int callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/409_j4_ffi_packed_three_int_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/409_j4_ffi_packed_three_int_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J409P { char c; int i; } __attribute__((packed));
void helper_set_cb_j409 (int (*)(struct J409P, struct J409P, struct J409P));
int helper_call_cb_j409 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J409P", {1, 2})
local q2 = ffi.new("struct J409P", {3, 4})
local q3 = ffi.new("struct J409P", {5, 6})
local f
f = ffi.callback("int (struct J409P, struct J409P, struct J409P)", function (a, b, c)
  f:free()
  return a.c + b.i + c.c
end)

do
  lib.helper_set_cb_j409(f)
  H.eq(lib.helper_call_cb_j409(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function (a, b, c) return a.c + b.i + c.c end)
  H.eq(lib.helper_call_cb_j409(), 10, "recovered three-packed int callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  H.eq(lib.helper_call_cb_j409(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("int (struct J409P, struct J409P, struct J409P)",
                         function () return 9 end)
  lib.helper_set_cb_j409(g)
  H.eq(lib.helper_call_cb_j409(), 9, "replacement three-packed int in C")
  g:free()
  H.eq(lib.helper_call_cb_j409(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/409_j4_ffi_packed_three_int_c ok")
