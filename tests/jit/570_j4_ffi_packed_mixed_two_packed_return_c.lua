-- jit/570_j4_ffi_packed_mixed_two_packed_return_c.lua -- mixed 2 packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/570_j4_ffi_packed_mixed_two_packed_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/570_j4_ffi_packed_mixed_two_packed_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J570P { char c; int i; } __attribute__((packed));
void helper_set_cb_j570 (struct J570P (*)(int, struct J570P, struct J570P));
int helper_call_cb_j570 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, a, b)
    return ffi.new("struct J570P", { a.c + b.c, a.i + b.i + k })
  end
end

local a = ffi.new("struct J570P", { 1, 2 })
local b = ffi.new("struct J570P", { 3, 4 })
local f = ffi.callback("struct J570P (int, struct J570P, struct J570P)", make())
lib.helper_set_cb_j570(f)

do
  local r = f(10, a, b)
  H.eq(r.c, 4, "direct mixed two packed return c")
  H.eq(r.i, 16, "direct mixed two packed return i")
end

do H.eq(lib.helper_call_cb_j570(), 20, "C mixed two packed return") end

do
  local msg = "y570\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j570(), 0, "C mixed two packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed two packed return NUL length")
  H.eq(e, msg, "mixed two packed return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j570(), 20, "C mixed two packed recovered")
  f:free()
  H.raises(function () return f(10, a, b) end, "already freed")
  H.eq(lib.helper_call_cb_j570(), 0, "C mixed two packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/570_j4_ffi_packed_mixed_two_packed_return_c ok")
