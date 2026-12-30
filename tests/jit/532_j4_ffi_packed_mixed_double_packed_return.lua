-- jit/532_j4_ffi_packed_mixed_double_packed_return.lua -- double scalar mixed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/532_j4_ffi_packed_mixed_double_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/532_j4_ffi_packed_mixed_double_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J532P { char c; int i; } __attribute__((packed));
void helper_set_cb_j532 (struct J532P (*)(double, struct J532P));
int helper_call_cb_j532 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (d, p)
    return ffi.new("struct J532P", { p.c + 1, p.i + d * 2 })
  end
end

local p = ffi.new("struct J532P", { 1, 2 })
local f = ffi.callback("struct J532P (double, struct J532P)", make())
lib.helper_set_cb_j532(f)

do
  local r = f(3.5, p)
  H.eq(r.c, 2, "direct double mixed return c")
  H.eq(r.i, 9, "direct double mixed return i")
end

do H.eq(lib.helper_call_cb_j532(), 11, "C double mixed packed return") end

do
  local msg = "d532\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j532(), 0, "C double mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "double mixed NUL length")
  H.eq(e, msg, "double mixed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j532(), 11, "C double mixed recovered")
  f:free()
  H.raises(function () return f(3.5, p) end, "already freed")
  H.eq(lib.helper_call_cb_j532(), 0, "C double mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/532_j4_ffi_packed_mixed_double_packed_return ok")
