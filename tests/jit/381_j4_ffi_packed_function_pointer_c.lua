-- jit/381_j4_ffi_packed_function_pointer_c.lua -- packed fnptr callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/381_j4_ffi_packed_function_pointer_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/381_j4_ffi_packed_function_pointer_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J381P { char c; int i; } __attribute__((packed));
void helper_set_cb_j381 (int (*(*)(struct J381P, struct J381P, int))(int));
int helper_call_cb_j381 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J381P", {1, 2})
local q2 = ffi.new("struct J381P", {3, 4})
local f
f = ffi.callback("int (* (struct J381P, struct J381P, int))(int)", function ()
  f:free()
  return a
end)

do
  lib.helper_set_cb_j381(f)
  H.eq(lib.helper_call_cb_j381(), -1, "self-free C call returns NULL result")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return a end)
  H.eq(lib.helper_call_cb_j381(), 6, "recovered packed fnptr callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb_j381(), -1, "C-held callback tombstone returns NULL")
  local g = ffi.callback("int (* (struct J381P, struct J381P, int))(int)",
                         function () return a end)
  lib.helper_set_cb_j381(g)
  H.eq(lib.helper_call_cb_j381(), 6, "replacement fnptr callback in C")
  g:free()
  H.eq(lib.helper_call_cb_j381(), -1, "replacement tombstone returns NULL")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/381_j4_ffi_packed_function_pointer_c ok")
