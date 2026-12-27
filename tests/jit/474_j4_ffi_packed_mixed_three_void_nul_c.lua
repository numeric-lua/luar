-- jit/474_j4_ffi_packed_mixed_three_void_nul_c.lua -- void NUL errors via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/474_j4_ffi_packed_mixed_three_void_nul_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/474_j4_ffi_packed_mixed_three_void_nul_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J474P { char c; int i; } __attribute__((packed));
void helper_set_cb_j455 (void (*)(struct J474P, struct J474P, struct J474P, int));
void helper_call_cb_j455 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J474P", {1, 2})
local q2 = ffi.new("struct J474P", {3, 4})
local q3 = ffi.new("struct J474P", {5, 6})
local f = ffi.callback("void (struct J474P, struct J474P, struct J474P, int)", function ()
  error("v\0n", 0)
end)

do
  H.eq(f(q1, q2, q3, 7), nil, "direct void NUL error returns nothing")
  local e = ffi.callback_error()
  H.eq(#e, 3, "direct void NUL length")
  H.eq(e, "v\0n", "direct void NUL kept")
  H.eq(ffi.callback_error(), nil, "direct void NUL consumed")
end

do
  lib.helper_set_cb_j455(f)
  lib.helper_call_cb_j455()
  local e = ffi.callback_error()
  H.eq(#e, 3, "C void NUL length")
  H.eq(e, "v\0n", "C void NUL kept")
end

do
  local long = string.rep("A\0B", 100)
  f:set(function () error(long, 0) end)
  lib.helper_call_cb_j455()
  local e = ffi.callback_error()
  H.eq(#e, 300, "C void long NUL length")
  H.eq(e, long, "C void long NUL kept")
end

do
  f:set(function () error("s\0t", 0) end)
  H.eq(f(q1, q2, q3, 7), nil, "set void NUL error returns nothing")
  local e = ffi.callback_error()
  H.eq(#e, 3, "set void NUL length")
  H.eq(e, "s\0t", "set void NUL kept")
end

do
  local hits = 0
  f:set(function () hits = hits + 1 end)
  lib.helper_set_cb_j455(f)
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  lib.helper_call_cb_j455()
  H.eq(hits, 0, "C tombstone does not run receiver")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/474_j4_ffi_packed_mixed_three_void_nul_c ok")
