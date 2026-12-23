-- jit/385_j4_ffi_packed_enum_c.lua -- packed enum callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/385_j4_ffi_packed_enum_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/385_j4_ffi_packed_enum_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J385E { J385_A = 1, J385_B = 2 };
struct J385P { char c; int i; } __attribute__((packed));
void helper_set_cb_j385 (int (*)(struct J385P, struct J385P, int));
int helper_call_cb_j385 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J385P", {1, 2})
local q2 = ffi.new("struct J385P", {3, 4})
local f
f = ffi.callback("enum J385E (struct J385P, struct J385P, int)", function ()
  f:free()
  return ffi.cast("enum J385E", 9)
end)

do
  lib.helper_set_cb_j385(f)
  H.eq(lib.helper_call_cb_j385(), 0, "self-free C call returns zero")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return ffi.cast("enum J385E", 9) end)
  H.eq(lib.helper_call_cb_j385(), 9, "recovered packed enum callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb_j385(), 0, "C-held callback tombstone returns zero")
  local g = ffi.callback("enum J385E (struct J385P, struct J385P, int)",
                         function () return ffi.cast("enum J385E", 2) end)
  lib.helper_set_cb_j385(g)
  H.eq(lib.helper_call_cb_j385(), 2, "replacement enum callback in C")
  g:free()
  H.eq(lib.helper_call_cb_j385(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/385_j4_ffi_packed_enum_c ok")
