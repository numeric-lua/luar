-- jit/539_j4_ffi_packed_mixed_packed_then_pointer_scalar.lua -- scalar return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/539_j4_ffi_packed_mixed_packed_then_pointer_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/539_j4_ffi_packed_mixed_packed_then_pointer_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J539P { char c; int i; } __attribute__((packed));
void helper_set_cb_j539 (int (*)(struct J539P, struct J539P *));
int helper_call_cb_j539 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, q)
    return p.c + p.i + q.c + q.i
  end
end

local p = ffi.new("struct J539P", { 1, 2 })
local q = ffi.new("struct J539P", { 3, 4 })
local f = ffi.callback("int (struct J539P, struct J539P *)", make())
lib.helper_set_cb_j539(f)

do H.eq(f(p, q), 10, "direct packed-then-pointer scalar return") end
do H.eq(lib.helper_call_cb_j539(), 10, "C packed-then-pointer scalar return") end

do
  local msg = "r539\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j539(), 0, "C packed-then-pointer error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed-then-pointer scalar NUL length")
  H.eq(e, msg, "packed-then-pointer scalar NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j539(), 10, "C packed-then-pointer recovered")
  f:free()
  H.raises(function () return f(p, q) end, "already freed")
  H.eq(lib.helper_call_cb_j539(), 0, "C packed-then-pointer tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/539_j4_ffi_packed_mixed_packed_then_pointer_scalar ok")
