-- jit/533_j4_ffi_packed_mixed_packed_then_scalar.lua -- packed then scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/533_j4_ffi_packed_mixed_packed_then_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/533_j4_ffi_packed_mixed_packed_then_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J533P { char c; int i; } __attribute__((packed));
void helper_set_cb_j533 (struct J533P (*)(struct J533P, int));
int helper_call_cb_j533 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, k)
    return ffi.new("struct J533P", { p.c + 1, p.i + k })
  end
end

local p = ffi.new("struct J533P", { 1, 2 })
local f = ffi.callback("struct J533P (struct J533P, int)", make())
lib.helper_set_cb_j533(f)

do
  local r = f(p, 10)
  H.eq(r.c, 2, "direct packed-then-scalar c")
  H.eq(r.i, 12, "direct packed-then-scalar i")
end

do H.eq(lib.helper_call_cb_j533(), 14, "C packed-then-scalar return") end

do
  local msg = "s533\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j533(), 0, "C packed-then-scalar error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed-then-scalar NUL length")
  H.eq(e, msg, "packed-then-scalar NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j533(), 14, "C packed-then-scalar recovered")
  f:free()
  H.raises(function () return f(p, 10) end, "already freed")
  H.eq(lib.helper_call_cb_j533(), 0, "C packed-then-scalar tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/533_j4_ffi_packed_mixed_packed_then_scalar ok")
