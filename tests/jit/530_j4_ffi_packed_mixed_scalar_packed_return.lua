-- jit/530_j4_ffi_packed_mixed_scalar_packed_return.lua -- mixed packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/530_j4_ffi_packed_mixed_scalar_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/530_j4_ffi_packed_mixed_scalar_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J530P { char c; int i; } __attribute__((packed));
void helper_set_cb_j530 (struct J530P (*)(int, struct J530P));
int helper_call_cb_j530 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return ffi.new("struct J530P", { p.c + 1, p.i + k })
  end
end

local p = ffi.new("struct J530P", { 1, 2 })
local f = ffi.callback("struct J530P (int, struct J530P)", make())
lib.helper_set_cb_j530(f)

do
  local r = f(10, p)
  H.eq(r.c, 2, "direct mixed packed return c")
  H.eq(r.i, 12, "direct mixed packed return i")
end

do H.eq(lib.helper_call_cb_j530(), 14, "C mixed packed return") end

do
  local msg = "m530\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j530(), 0, "C mixed packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed packed NUL length")
  H.eq(e, msg, "mixed packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j530(), 14, "C mixed packed recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j530(), 0, "C mixed packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/530_j4_ffi_packed_mixed_scalar_packed_return ok")
