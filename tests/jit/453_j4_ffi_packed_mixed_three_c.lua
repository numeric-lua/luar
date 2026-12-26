-- jit/453_j4_ffi_packed_mixed_three_c.lua -- scalar + 3 packed callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/453_j4_ffi_packed_mixed_three_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/453_j4_ffi_packed_mixed_three_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J453P { char c; int i; } __attribute__((packed));
void helper_set_cb_j453 (int (*)(struct J453P, struct J453P, struct J453P, int));
int helper_call_cb_j453 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J453P", {1, 2})
local q2 = ffi.new("struct J453P", {3, 4})
local q3 = ffi.new("struct J453P", {5, 6})
local f
f = ffi.callback("int (struct J453P, struct J453P, struct J453P, int)",
                 function (a, b, c, k)
  f:free()
  return a.c + b.i + c.c + k
end)

do
  H.eq(f(q1, q2, q3, 7), 0, "direct scalar+3 packed self-free contained")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "direct self-free rejected while active")
end
do
  lib.helper_set_cb_j453(f)
  H.eq(lib.helper_call_cb_j453(), 0, "C self-free returns zero")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function (a, b, c, k) return a.c + b.i + c.c + k end)
  H.eq(lib.helper_call_cb_j453(), 17, "recovered scalar+3 packed callback in C")
end

do
  f:set(function (a, b, c, k)
    f:set(function (x, y, z, w) return x.c + y.i + z.c + w + 100 end)
    return a.c + b.i + c.c + k
  end)
  H.eq(lib.helper_call_cb_j453(), 17, "C active set old receiver result")
  H.eq(lib.helper_call_cb_j453(), 117, "C active set new receiver result")
end

do
  local msg = "m453\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j453(), 0, "C NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 6, "C NUL error length")
  H.eq(e, msg, "C NUL error kept")
  H.eq(ffi.callback_error(), nil, "C NUL error consumed")
end

f:free()
do
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/453_j4_ffi_packed_mixed_three_c ok")
