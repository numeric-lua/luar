-- jit/567_j4_ffi_packed_incompatible_return.lua -- all-packed incompatible return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/567_j4_ffi_packed_incompatible_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/567_j4_ffi_packed_incompatible_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J567P { char c; int i; } __attribute__((packed));
struct J567Q { int a; int b; };
void helper_set_cb_j567 (struct J567P (*)(struct J567P));
int helper_call_cb_j567 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J567P", { 1, 2 })
local bad = ffi.new("struct J567Q", { 7, 8 })
local f = ffi.callback("struct J567P (struct J567P)", function ()
  return bad
end)
lib.helper_set_cb_j567(f)

do
  local r = f(p)
  H.eq(r.c, 0, "direct all-packed incompatible c zeroed")
  H.eq(r.i, 0, "direct all-packed incompatible i zeroed")
  H.eq(ffi.callback_error(), "packed callback returned an incompatible value",
       "all-packed incompatible error message")
end

do
  H.eq(lib.helper_call_cb_j567(), 0, "C all-packed incompatible zeroes")
  H.eq(ffi.callback_error(), "packed callback returned an incompatible value",
       "C all-packed incompatible error message")
end

do
  local msg = "o567\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j567(), 0, "C all-packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "all-packed incompatible NUL length")
  H.eq(e, msg, "all-packed incompatible NUL kept")
end

do
  f:set(function () return ffi.new("struct J567P", { 2, 3 }) end)
  H.eq(lib.helper_call_cb_j567(), 5, "C all-packed incompatible recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j567(), 0, "C all-packed incompatible tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/567_j4_ffi_packed_incompatible_return ok")
