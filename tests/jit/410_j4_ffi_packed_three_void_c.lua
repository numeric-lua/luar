-- jit/410_j4_ffi_packed_three_void_c.lua -- 3 packed void callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/410_j4_ffi_packed_three_void_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/410_j4_ffi_packed_three_void_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J410P { char c; int i; } __attribute__((packed));
void helper_set_cb_j410 (void (*)(struct J410P, struct J410P, struct J410P));
void helper_call_cb_j410 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J410P", {1, 2})
local q2 = ffi.new("struct J410P", {3, 4})
local q3 = ffi.new("struct J410P", {5, 6})
local hits = 0
local f = ffi.callback("void (struct J410P, struct J410P, struct J410P)", function ()
  hits = hits + 1
end)

do
  lib.helper_set_cb_j410(f)
  lib.helper_call_cb_j410()
  H.eq(hits, 1, "C invokes three-packed void callback")
end

do
  f:set(function () error("e410") end)
  lib.helper_call_cb_j410()
  H.eq(hits, 1, "erroring callback contained")
  H.check(ffi.callback_error():find("e410", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  lib.helper_call_cb_j410()
  H.eq(hits, 1, "C tombstone does not run receiver")
end

do
  local g = ffi.callback("void (struct J410P, struct J410P, struct J410P)",
                         function () hits = hits + 1 end)
  lib.helper_set_cb_j410(g)
  lib.helper_call_cb_j410()
  H.eq(hits, 2, "replacement callback invoked from C")
  g:free()
  lib.helper_call_cb_j410()
  H.eq(hits, 2, "replacement tombstone does not run receiver")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/410_j4_ffi_packed_three_void_c ok")
