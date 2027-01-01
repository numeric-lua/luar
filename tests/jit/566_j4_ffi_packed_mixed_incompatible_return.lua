-- jit/566_j4_ffi_packed_mixed_incompatible_return.lua -- incompatible return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/566_j4_ffi_packed_mixed_incompatible_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/566_j4_ffi_packed_mixed_incompatible_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J566P { char c; int i; } __attribute__((packed));
struct J566Q { int a; int b; };
void helper_set_cb_j566 (struct J566P (*)(int, struct J566P));
int helper_call_cb_j566 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J566P", { 1, 2 })
local bad = ffi.new("struct J566Q", { 7, 8 })
local f = ffi.callback("struct J566P (int, struct J566P)", function ()
  return bad
end)
lib.helper_set_cb_j566(f)

do
  local r = f(10, p)
  H.eq(r.c, 0, "direct incompatible return c zeroed")
  H.eq(r.i, 0, "direct incompatible return i zeroed")
  H.eq(ffi.callback_error(), "packed callback returned an incompatible value",
       "incompatible return error message")
end

do
  H.eq(lib.helper_call_cb_j566(), 0, "C incompatible return zeroes")
  H.eq(ffi.callback_error(), "packed callback returned an incompatible value",
       "C incompatible return error message")
end

do
  local msg = "n566\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j566(), 0, "C mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed incompatible NUL length")
  H.eq(e, msg, "mixed incompatible NUL kept")
end

do
  f:set(function () return ffi.new("struct J566P", { 2, 3 }) end)
  H.eq(lib.helper_call_cb_j566(), 5, "C incompatible recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j566(), 0, "C incompatible tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/566_j4_ffi_packed_mixed_incompatible_return ok")
