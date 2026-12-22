-- jit/368_j4_ffi_packed_callback_self_free_c.lua -- packed self-free via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/368_j4_ffi_packed_callback_self_free_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/368_j4_ffi_packed_callback_self_free_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J368P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct J368P, struct J368P, int));
int helper_call_cb573 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J368P", {1, 2})
local q2 = ffi.new("struct J368P", {3, 4})
local f
f = ffi.callback("int (struct J368P, struct J368P, int)", function (a, b, k)
  f:free()
  return a.c + b.i + k
end)

do
  lib.helper_set_cb573(f)
  H.eq(lib.helper_call_cb573(), 0, "self-free C call fails cleanly")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function (a, b, k) return a.c + b.i + k end)
  H.eq(f(q1, q2, 5), 10, "recovered direct packed callback")
end

do
  local g = ffi.callback("int (struct J368P, struct J368P, int)",
                         function (a, b, k) return a.c + b.i + k end)
  lib.helper_set_cb573(g)
  H.eq(lib.helper_call_cb573(), 10, "replacement packed callback in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
  H.eq(lib.helper_call_cb573(), 10, "C-held replacement still live")
end

do
  local g = ffi.callback("int (struct J368P, struct J368P, int)",
                         function (a, b, k) return a.i + b.c + k end)
  lib.helper_set_cb573(g)
  H.eq(lib.helper_call_cb573(), 10, "new packed callback in C")
  g:free()
  H.eq(lib.helper_call_cb573(), 0, "replacement tombstone returns zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/368_j4_ffi_packed_callback_self_free_c ok")
