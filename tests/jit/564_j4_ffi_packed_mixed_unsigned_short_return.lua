-- jit/564_j4_ffi_packed_mixed_unsigned_short_return.lua -- unsigned short return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/564_j4_ffi_packed_mixed_unsigned_short_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/564_j4_ffi_packed_mixed_unsigned_short_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J564P { char c; int i; } __attribute__((packed));
void helper_set_cb_j564 (unsigned short (*)(int, struct J564P));
int helper_call_cb_j564 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return k
  end
end

local p = ffi.new("struct J564P", { 1, 2 })
local f = ffi.callback("unsigned short (int, struct J564P)", make())
lib.helper_set_cb_j564(f)

do
  H.eq(f(70000, p), 4464, "direct unsigned short return narrows 70000")
  H.eq(f(-2, p), 65534, "direct unsigned short return wraps -2")
end

do
  H.eq(lib.helper_call_cb_j564(70000), 4464, "C unsigned short return narrows 70000")
  H.eq(lib.helper_call_cb_j564(-2), 65534, "C unsigned short return wraps -2")
end

do
  local msg = "h564\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j564(70000), 0, "C unsigned short error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "unsigned short return NUL length")
  H.eq(e, msg, "unsigned short return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j564(70000), 4464, "C unsigned short return recovered")
  f:free()
  H.raises(function () return f(70000, p) end, "already freed")
  H.eq(lib.helper_call_cb_j564(70000), 0, "C unsigned short return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/564_j4_ffi_packed_mixed_unsigned_short_return ok")
