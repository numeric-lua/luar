-- jit/383_j4_ffi_packed_data_pointer_c.lua -- packed data pointer via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/383_j4_ffi_packed_data_pointer_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/383_j4_ffi_packed_data_pointer_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J383P { char c; int i; } __attribute__((packed));
void helper_set_cb_j383 (int * (*)(struct J383P, struct J383P, int));
int helper_call_cb_j383 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q1 = ffi.new("struct J383P", {1, 2})
local q2 = ffi.new("struct J383P", {3, 4})
local f
f = ffi.callback("int * (struct J383P, struct J383P, int)", function ()
  f:free()
  return arr
end)

do
  lib.helper_set_cb_j383(f)
  H.eq(lib.helper_call_cb_j383(), -1, "self-free C call returns NULL")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return arr end)
  H.eq(lib.helper_call_cb_j383(), 7, "recovered packed data pointer in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb_j383(), -1, "C-held callback tombstone returns NULL")
  local g = ffi.callback("int * (struct J383P, struct J383P, int)",
                         function () return arr + 1 end)
  lib.helper_set_cb_j383(g)
  H.eq(lib.helper_call_cb_j383(), 8, "replacement data pointer in C")
  g:free()
  H.eq(lib.helper_call_cb_j383(), -1, "replacement tombstone returns NULL")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/383_j4_ffi_packed_data_pointer_c ok")
