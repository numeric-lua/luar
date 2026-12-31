-- jit/558_j4_ffi_packed_enum_return.lua -- all-packed enum return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/558_j4_ffi_packed_enum_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/558_j4_ffi_packed_enum_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
enum J558E { J558_NEG = -5, J558_POS = 2 };
struct J558P { char c; int i; } __attribute__((packed));
void helper_set_cb_j558 (enum J558E (*)(struct J558P));
int helper_call_cb_j558 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J558P", { 1, 2 })
local f = ffi.callback("enum J558E (struct J558P)", function (x)
  if x.c == 1 then return -5 end
  return 2
end)
lib.helper_set_cb_j558(f)

do
  H.eq(f(p), -5, "direct packed enum return neg")
  H.eq(f(ffi.new("struct J558P", { 9, 2 })), 2, "direct packed enum return pos")
end

do
  H.eq(lib.helper_call_cb_j558(), -5, "C packed enum return neg")
  f:set(function () return 2 end)
  H.eq(lib.helper_call_cb_j558(), 2, "C packed enum return pos")
end

do
  local msg = "e558\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j558(), 0, "C packed enum error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed enum NUL length")
  H.eq(e, msg, "packed enum NUL kept")
end

do
  f:set(function (x) return x.c == 1 and -5 or 2 end)
  H.eq(lib.helper_call_cb_j558(), -5, "C packed enum recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j558(), 0, "C packed enum tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/558_j4_ffi_packed_enum_return ok")
