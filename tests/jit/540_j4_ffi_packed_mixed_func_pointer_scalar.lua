-- jit/540_j4_ffi_packed_mixed_func_pointer_scalar.lua -- func ptr scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/540_j4_ffi_packed_mixed_func_pointer_scalar: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/540_j4_ffi_packed_mixed_func_pointer_scalar: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J540P { char c; int i; } __attribute__((packed));
void helper_set_cb_j540 (int (*)(int (*)(int), struct J540P));
int helper_call_cb_j540 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make (fn)
  return function (f, p)
    return f(p.i) + p.c
  end
end

local p = ffi.new("struct J540P", { 1, 2 })
local lua_fn = function (x) return x * 2 end
local f = ffi.callback("int (int (*)(int), struct J540P)", make())
lib.helper_set_cb_j540(f)

do H.eq(f(lua_fn, p), 5, "direct func pointer scalar mixed") end
do H.eq(lib.helper_call_cb_j540(), 5, "C func pointer scalar mixed") end

do
  local msg = "f540\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j540(), 0, "C func pointer error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "func pointer NUL length")
  H.eq(e, msg, "func pointer NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j540(), 5, "C func pointer recovered")
  f:free()
  H.raises(function () return f(lua_fn, p) end, "already freed")
  H.eq(lib.helper_call_cb_j540(), 0, "C func pointer tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/540_j4_ffi_packed_mixed_func_pointer_scalar ok")
