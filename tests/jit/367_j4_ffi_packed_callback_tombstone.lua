-- jit/367_j4_ffi_packed_callback_tombstone.lua -- packed callback tombstone.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/367_j4_ffi_packed_callback_tombstone: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/367_j4_ffi_packed_callback_tombstone: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J367P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct J367P, struct J367P, int));
int helper_call_cb573 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local q1 = ffi.new("struct J367P", {1, 2})
local q2 = ffi.new("struct J367P", {3, 4})
local f = ffi.callback("int (struct J367P, struct J367P, int)",
                       function (a, b, k) return a.c + b.i + k end)

do
  lib.helper_set_cb573(f)
  H.eq(lib.helper_call_cb573(), 10, "C packed callback call")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do H.eq(lib.helper_call_cb573(), 0, "C packed tombstone returns zero") end

do
  local g = ffi.callback("int (struct J367P, struct J367P, int)",
                         function (a, b, k) return a.i + b.c + k end)
  lib.helper_set_cb573(g)
  H.eq(lib.helper_call_cb573(), 10, "new packed callback in C")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/367_j4_ffi_packed_callback_tombstone ok")
