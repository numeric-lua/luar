-- jit/534_j4_ffi_packed_mixed_float_packed_return.lua -- float scalar mixed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/534_j4_ffi_packed_mixed_float_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/534_j4_ffi_packed_mixed_float_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J534P { char c; int i; } __attribute__((packed));
void helper_set_cb_j534 (struct J534P (*)(float, struct J534P));
int helper_call_cb_j534 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (d, p)
    return ffi.new("struct J534P", { p.c + 1, p.i + d * 2 })
  end
end

local p = ffi.new("struct J534P", { 1, 2 })
local f = ffi.callback("struct J534P (float, struct J534P)", make())
lib.helper_set_cb_j534(f)

do
  local r = f(3.5, p)
  H.eq(r.c, 2, "direct float mixed return c")
  H.eq(r.i, 9, "direct float mixed return i")
end

do H.eq(lib.helper_call_cb_j534(), 11, "C float mixed packed return") end

do
  local msg = "g534\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j534(), 0, "C float mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "float mixed NUL length")
  H.eq(e, msg, "float mixed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j534(), 11, "C float mixed recovered")
  f:free()
  H.raises(function () return f(3.5, p) end, "already freed")
  H.eq(lib.helper_call_cb_j534(), 0, "C float mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/534_j4_ffi_packed_mixed_float_packed_return ok")
