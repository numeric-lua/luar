-- jit/549_j4_ffi_packed_mixed_pointer_two_packed.lua -- pointer + two packed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/549_j4_ffi_packed_mixed_pointer_two_packed: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/549_j4_ffi_packed_mixed_pointer_two_packed: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J549P { char c; int i; } __attribute__((packed));
void helper_set_cb_j549 (int (*)(struct J549P *, struct J549P, struct J549P));
int helper_call_cb_j549 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, q, r)
    return p.c + p.i + q.c + q.i + r.c + r.i
  end
end

local p = ffi.new("struct J549P", { 1, 2 })
local q = ffi.new("struct J549P", { 3, 4 })
local r = ffi.new("struct J549P", { 5, 6 })
local f = ffi.callback("int (struct J549P *, struct J549P, struct J549P)", make())
lib.helper_set_cb_j549(f)

do H.eq(f(p, q, r), 21, "direct pointer two packed") end
do H.eq(lib.helper_call_cb_j549(), 21, "C pointer two packed") end

do
  local msg = "q549\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j549(), 0, "C pointer two packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pointer two packed NUL length")
  H.eq(e, msg, "pointer two packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j549(), 21, "C pointer two packed recovered")
  f:free()
  H.raises(function () return f(p, q, r) end, "already freed")
  H.eq(lib.helper_call_cb_j549(), 0, "C pointer two packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/549_j4_ffi_packed_mixed_pointer_two_packed ok")
