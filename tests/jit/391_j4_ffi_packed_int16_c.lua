-- jit/391_j4_ffi_packed_int16_c.lua -- packed int16 callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/391_j4_ffi_packed_int16_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/391_j4_ffi_packed_int16_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J391P { char c; int i; } __attribute__((packed));
void helper_set_cb_j391 (short (*)(struct J391P, struct J391P, int));
short helper_call_cb_j391 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J391P", {1, 2})
local q2 = ffi.new("struct J391P", {3, 4})
local f
f = ffi.callback("short (struct J391P, struct J391P, int)", function ()
  f:free()
  return 65530
end)

do
  lib.helper_set_cb_j391(f)
  H.eq(lib.helper_call_cb_j391(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 65530 end)
  H.eq(lib.helper_call_cb_j391(), -6, "recovered packed int16 callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb_j391(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("short (struct J391P, struct J391P, int)",
                         function () return 65535 end)
  lib.helper_set_cb_j391(g)
  H.eq(lib.helper_call_cb_j391(), -1, "replacement int16 callback in C")
  g:free()
  H.eq(lib.helper_call_cb_j391(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/391_j4_ffi_packed_int16_c ok")
