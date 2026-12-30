-- jit/538_j4_ffi_packed_mixed_packed_then_pointer.lua -- packed then pointer.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/538_j4_ffi_packed_mixed_packed_then_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/538_j4_ffi_packed_mixed_packed_then_pointer: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J538P { char c; int i; } __attribute__((packed));
void helper_set_cb_j538 (struct J538P (*)(struct J538P, struct J538P *));
int helper_call_cb_j538 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, q)
    return ffi.new("struct J538P", { p.c + q.c, p.i + q.i })
  end
end

local p = ffi.new("struct J538P", { 1, 2 })
local q = ffi.new("struct J538P", { 3, 4 })
local f = ffi.callback("struct J538P (struct J538P, struct J538P *)", make())
lib.helper_set_cb_j538(f)

do
  local r = f(p, q)
  H.eq(r.c, 4, "direct packed-then-pointer c")
  H.eq(r.i, 6, "direct packed-then-pointer i")
end

do H.eq(lib.helper_call_cb_j538(), 10, "C packed-then-pointer return") end

do
  local msg = "q538\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j538(), 0, "C packed-then-pointer error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed-then-pointer NUL length")
  H.eq(e, msg, "packed-then-pointer NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j538(), 10, "C packed-then-pointer recovered")
  f:free()
  H.raises(function () return f(p, q) end, "already freed")
  H.eq(lib.helper_call_cb_j538(), 0, "C packed-then-pointer tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/538_j4_ffi_packed_mixed_packed_then_pointer ok")
