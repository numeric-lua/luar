-- jit/537_j4_ffi_packed_mixed_pointer_packed_return.lua -- pointer scalar return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/537_j4_ffi_packed_mixed_pointer_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/537_j4_ffi_packed_mixed_pointer_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J537P { char c; int i; } __attribute__((packed));
void helper_set_cb_j537 (struct J537P (*)(struct J537P *, struct J537P));
int helper_call_cb_j537 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, q)
    return ffi.new("struct J537P", { p.c + q.c, p.i + q.i })
  end
end

local p = ffi.new("struct J537P", { 1, 2 })
local q = ffi.new("struct J537P", { 3, 4 })
local f = ffi.callback("struct J537P (struct J537P *, struct J537P)", make())
lib.helper_set_cb_j537(f)

do
  local r = f(p, q)
  H.eq(r.c, 4, "direct pointer mixed return c")
  H.eq(r.i, 6, "direct pointer mixed return i")
end

do H.eq(lib.helper_call_cb_j537(), 10, "C pointer mixed packed return") end

do
  local msg = "o537\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j537(), 0, "C pointer mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pointer mixed NUL length")
  H.eq(e, msg, "pointer mixed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j537(), 10, "C pointer mixed recovered")
  f:free()
  H.raises(function () return f(p, q) end, "already freed")
  H.eq(lib.helper_call_cb_j537(), 0, "C pointer mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/537_j4_ffi_packed_mixed_pointer_packed_return ok")
