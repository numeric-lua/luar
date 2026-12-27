-- jit/469_j4_ffi_packed_mixed_three_function_pointer_c.lua -- fnptr via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/469_j4_ffi_packed_mixed_three_function_pointer_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/469_j4_ffi_packed_mixed_three_function_pointer_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J469P { char c; int i; } __attribute__((packed));
void helper_set_cb_j469 (int (*(*)(struct J469P, struct J469P, struct J469P, int))(int));
int helper_call_cb_j469 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J469P", {1, 2})
local q2 = ffi.new("struct J469P", {3, 4})
local q3 = ffi.new("struct J469P", {5, 6})
local f
f = ffi.callback("int (* (struct J469P, struct J469P, struct J469P, int))(int)", function ()
  f:free()
  return a
end)

do
  lib.helper_set_cb_j469(f)
  H.eq(lib.helper_call_cb_j469(), -1, "C self-free returns NULL")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return a end)
  H.eq(lib.helper_call_cb_j469(), 6, "recovered scalar+3 packed fnptr in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j469(), -1, "C-held callback tombstone returns NULL")
  local g = ffi.callback("int (* (struct J469P, struct J469P, struct J469P, int))(int)",
                         function () return a end)
  lib.helper_set_cb_j469(g)
  H.eq(lib.helper_call_cb_j469(), 6, "replacement scalar+3 packed fnptr in C")
  g:free()
  H.eq(lib.helper_call_cb_j469(), -1, "replacement tombstone returns NULL")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/469_j4_ffi_packed_mixed_three_function_pointer_c ok")
