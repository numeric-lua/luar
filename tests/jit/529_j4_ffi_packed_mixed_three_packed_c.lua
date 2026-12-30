-- jit/529_j4_ffi_packed_mixed_three_packed_c.lua -- scalar + three packed args.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/529_j4_ffi_packed_mixed_three_packed_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/529_j4_ffi_packed_mixed_three_packed_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J529P { char c; int i; } __attribute__((packed));
void helper_set_cb_j529 (int (*)(int, struct J529P, struct J529P, struct J529P));
int helper_call_cb_j529 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, a, b, c)
    return k + a.c + a.i + b.c + b.i + c.c + c.i
  end
end

local a = ffi.new("struct J529P", { 1, 2 })
local b = ffi.new("struct J529P", { 3, 4 })
local c = ffi.new("struct J529P", { 5, 6 })
local f = ffi.callback("int (int, struct J529P, struct J529P, struct J529P)", make())
lib.helper_set_cb_j529(f)

do H.eq(f(10, a, b, c), 31, "direct mixed three packed args") end
do H.eq(lib.helper_call_cb_j529(), 31, "C mixed three packed args") end

do
  local msg = "k529\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j529(), 0, "C mixed three packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed three packed NUL length")
  H.eq(e, msg, "mixed three packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j529(), 31, "C mixed three packed recovered")
  f:free()
  H.raises(function () return f(10, a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j529(), 0, "C mixed three packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/529_j4_ffi_packed_mixed_three_packed_c ok")
