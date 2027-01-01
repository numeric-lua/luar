-- jit/561_j4_ffi_packed_mixed_unsigned_char_return.lua -- unsigned char return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/561_j4_ffi_packed_mixed_unsigned_char_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/561_j4_ffi_packed_mixed_unsigned_char_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J561P { char c; int i; } __attribute__((packed));
void helper_set_cb_j561 (unsigned char (*)(int, struct J561P));
int helper_call_cb_j561 (int);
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

local p = ffi.new("struct J561P", { 1, 2 })
local f = ffi.callback("unsigned char (int, struct J561P)", make())
lib.helper_set_cb_j561(f)

do
  H.eq(f(300, p), 44, "direct unsigned char return narrows 300")
  H.eq(f(-2, p), 254, "direct unsigned char return wraps -2")
end

do
  H.eq(lib.helper_call_cb_j561(300), 44, "C unsigned char return narrows 300")
  H.eq(lib.helper_call_cb_j561(-2), 254, "C unsigned char return wraps -2")
end

do
  local msg = "u561\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j561(300), 0, "C unsigned char error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "unsigned char return NUL length")
  H.eq(e, msg, "unsigned char return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j561(300), 44, "C unsigned char return recovered")
  f:free()
  H.raises(function () return f(300, p) end, "already freed")
  H.eq(lib.helper_call_cb_j561(300), 0, "C unsigned char return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/561_j4_ffi_packed_mixed_unsigned_char_return ok")
