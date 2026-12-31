-- jit/551_j4_ffi_packed_mixed_bool_scalar_return.lua -- mixed bool + return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/551_j4_ffi_packed_mixed_bool_scalar_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/551_j4_ffi_packed_mixed_bool_scalar_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J551P { char c; int i; } __attribute__((packed));
void helper_set_cb_j551 (struct J551P (*)(bool, struct J551P));
int helper_call_cb_j551 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (b, p)
    if type(b) ~= "boolean" then
      return ffi.new("struct J551P", { 50, 50 })
    end
    return ffi.new("struct J551P", { p.c + (b and 2 or 0),
                                     p.i + (b and 4 or 0) })
  end
end

local p = ffi.new("struct J551P", { 1, 2 })
local f = ffi.callback("struct J551P (bool, struct J551P)", make())
lib.helper_set_cb_j551(f)

do
  local rt = f(true, p)
  H.eq(rt.c, 3, "direct mixed bool return true c")
  H.eq(rt.i, 6, "direct mixed bool return true i")
  local rf = f(false, p)
  H.eq(rf.c, 1, "direct mixed bool return false c")
  H.eq(rf.i, 2, "direct mixed bool return false i")
end

do
  H.eq(lib.helper_call_cb_j551(1), 9, "C mixed bool return true")
  H.eq(lib.helper_call_cb_j551(0), 3, "C mixed bool return false")
end

do
  local msg = "b551\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j551(1), 0, "C mixed bool return error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed bool return NUL length")
  H.eq(e, msg, "mixed bool return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j551(1), 9, "C mixed bool return recovered")
  f:free()
  H.raises(function () return f(true, p) end, "already freed")
  H.eq(lib.helper_call_cb_j551(1), 0, "C mixed bool return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/551_j4_ffi_packed_mixed_bool_scalar_return ok")
