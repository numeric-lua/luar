-- jit/392_j4_ffi_packed_uint16_c.lua -- packed uint16 callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/392_j4_ffi_packed_uint16_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/392_j4_ffi_packed_uint16_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J392P { char c; int i; } __attribute__((packed));
void helper_set_cb_j392 (unsigned short (*)(struct J392P, struct J392P, int));
unsigned short helper_call_cb_j392 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J392P", {1, 2})
local q2 = ffi.new("struct J392P", {3, 4})
local f
f = ffi.callback("unsigned short (struct J392P, struct J392P, int)", function ()
  f:free()
  return 65530
end)

do
  lib.helper_set_cb_j392(f)
  H.eq(lib.helper_call_cb_j392(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return 65530 end)
  H.eq(lib.helper_call_cb_j392(), 65530, "recovered packed uint16 callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb_j392(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("unsigned short (struct J392P, struct J392P, int)",
                         function () return -1 end)
  lib.helper_set_cb_j392(g)
  H.eq(lib.helper_call_cb_j392(), 65535, "replacement uint16 callback in C")
  g:free()
  H.eq(lib.helper_call_cb_j392(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/392_j4_ffi_packed_uint16_c ok")
