-- jit/547_j4_ffi_packed_bool_return.lua -- packed callback bool return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/547_j4_ffi_packed_bool_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/547_j4_ffi_packed_bool_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J547P { char c; int i; } __attribute__((packed));
void helper_set_cb_j547 (bool (*)(struct J547P));
int helper_call_cb_j547 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J547P", { 1, 2 })
local f = ffi.callback("bool (struct J547P)", function (x) return x.i == 2 end)
lib.helper_set_cb_j547(f)

do H.eq(f(p), 1, "direct packed bool return true numeric") end
do H.eq(lib.helper_call_cb_j547(), 1, "C packed bool return true") end

do
  f:set(function () return false end)
  H.eq(f(p), 0, "direct packed bool return false numeric")
  H.eq(lib.helper_call_cb_j547(), 0, "C packed bool return false")
end

do
  local msg = "b547\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j547(), 0, "C packed bool error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed bool NUL length")
  H.eq(e, msg, "packed bool NUL kept")
end

do
  f:set(function (x) return x.i == 2 end)
  H.eq(lib.helper_call_cb_j547(), 1, "C packed bool recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j547(), 0, "C packed bool tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/547_j4_ffi_packed_bool_return ok")
