-- jit/455_j4_ffi_packed_mixed_three_void_c.lua -- scalar+3 packed void.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/455_j4_ffi_packed_mixed_three_void_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/455_j4_ffi_packed_mixed_three_void_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J455P { char c; int i; } __attribute__((packed));
void helper_set_cb_j455 (void (*)(struct J455P, struct J455P, struct J455P, int));
void helper_call_cb_j455 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J455P", {1, 2})
local q2 = ffi.new("struct J455P", {3, 4})
local q3 = ffi.new("struct J455P", {5, 6})
local hits = 0
local f = ffi.callback("void (struct J455P, struct J455P, struct J455P, int)",
                       function () hits = hits + 1 end)

do
  lib.helper_set_cb_j455(f)
  lib.helper_call_cb_j455()
  H.eq(hits, 1, "C invokes scalar+3 packed void callback")
end

do
  f:set(function () error("e455") end)
  lib.helper_call_cb_j455()
  H.eq(hits, 1, "erroring callback contained")
  H.check(ffi.callback_error():find("e455", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  lib.helper_call_cb_j455()
  H.eq(hits, 1, "C tombstone does not run receiver")
end

do
  local g = ffi.callback("void (struct J455P, struct J455P, struct J455P, int)",
                         function () hits = hits + 1 end)
  lib.helper_set_cb_j455(g)
  lib.helper_call_cb_j455()
  H.eq(hits, 2, "replacement callback invoked from C")
  g:free()
  lib.helper_call_cb_j455()
  H.eq(hits, 2, "replacement tombstone does not run receiver")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/455_j4_ffi_packed_mixed_three_void_c ok")
