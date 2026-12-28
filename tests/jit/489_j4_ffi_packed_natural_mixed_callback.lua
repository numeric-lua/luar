-- jit/489_j4_ffi_packed_natural_mixed_callback.lua -- natural packed + scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/489_j4_ffi_packed_natural_mixed_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/489_j4_ffi_packed_natural_mixed_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J489P8 { int a; int b; } __attribute__((packed));
void helper_set_cb_j489 (int (*)(int, struct J489P8));
int helper_call_cb_j489 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J489P8", { 40, 2 })
local f = ffi.callback("int (int, struct J489P8)", function (k, v)
  return k + v.a + v.b
end)

do H.eq(f(5, p), 47, "direct natural packed scalar callback") end
do
  lib.helper_set_cb_j489(f)
  H.eq(lib.helper_call_cb_j489(), 47, "C natural packed scalar callback")
end

do
  f:set(function (k, v)
    f:set(function (x, y) return x + y.a + y.b + 100 end)
    return k + v.a + v.b
  end)
  H.eq(lib.helper_call_cb_j489(), 47, "C natural packed active set old")
  H.eq(lib.helper_call_cb_j489(), 147, "C natural packed active set new")
end

do
  local msg = "n489\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j489(), 0, "C natural packed error contained")
  local e = ffi.callback_error()
  H.eq(#e, 6, "natural packed NUL length")
  H.eq(e, msg, "natural packed NUL kept")
end

do
  f:set(function (k, v) return k + v.a + v.b end)
  H.eq(lib.helper_call_cb_j489(), 47, "C natural packed recovered")
  f:free()
  H.raises(function () return f(5, p) end, "already freed")
  H.eq(lib.helper_call_cb_j489(), 0, "C natural packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/489_j4_ffi_packed_natural_mixed_callback ok")
