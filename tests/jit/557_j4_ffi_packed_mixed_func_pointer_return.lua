-- jit/557_j4_ffi_packed_mixed_func_pointer_return.lua -- func ptr return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/557_j4_ffi_packed_mixed_func_pointer_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/557_j4_ffi_packed_mixed_func_pointer_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
typedef int (*J557FN) (int);
struct J557P { char c; int i; } __attribute__((packed));
void helper_set_cb_j557 (J557FN (*)(int, struct J557P));
int helper_call_cb_j557 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return ffi.cast("J557FN", ffi.C.abs)
  end
end

local p = ffi.new("struct J557P", { 1, 2 })
local f = ffi.callback("J557FN (int, struct J557P)", make())
lib.helper_set_cb_j557(f)

do
  local fn = f(10, p)
  H.eq(fn(-7), 7, "direct mixed func pointer return")
end

do H.eq(lib.helper_call_cb_j557(), 7, "C mixed func pointer return") end

do
  local msg = "t557\0e"
  f:set(function () error(msg, 0) end)
  H.eq(f(10, p), nil, "direct mixed func pointer error nil")
  H.eq(lib.helper_call_cb_j557(), -1, "C mixed func pointer error NULL")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed func pointer NUL length")
  H.eq(e, msg, "mixed func pointer NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j557(), 7, "C mixed func pointer recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j557(), -1, "C mixed func pointer tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/557_j4_ffi_packed_mixed_func_pointer_return ok")
