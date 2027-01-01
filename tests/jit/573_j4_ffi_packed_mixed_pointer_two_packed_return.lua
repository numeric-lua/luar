-- jit/573_j4_ffi_packed_mixed_pointer_two_packed_return.lua -- pointer + 2 packed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/573_j4_ffi_packed_mixed_pointer_two_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/573_j4_ffi_packed_mixed_pointer_two_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J573P { char c; int i; } __attribute__((packed));
void helper_set_cb_j573 (struct J573P (*)(struct J573P *, struct J573P, struct J573P));
int helper_call_cb_j573 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (p, q, r)
    return ffi.new("struct J573P", { p.c + q.c + r.c,
                                     p.i + q.i + r.i })
  end
end

local p = ffi.new("struct J573P", { 1, 2 })
local q = ffi.new("struct J573P", { 3, 4 })
local r = ffi.new("struct J573P", { 5, 6 })
local f = ffi.callback(
  "struct J573P (struct J573P *, struct J573P, struct J573P)", make())
lib.helper_set_cb_j573(f)

do
  local out = f(p, q, r)
  H.eq(out.c, 9, "direct pointer two packed return c")
  H.eq(out.i, 12, "direct pointer two packed return i")
end

do H.eq(lib.helper_call_cb_j573(), 21, "C pointer two packed return") end

do
  local msg = "u573\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j573(), 0, "C pointer two packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pointer two packed NUL length")
  H.eq(e, msg, "pointer two packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j573(), 21, "C pointer two packed recovered")
  f:free()
  H.raises(function () return f(p, q, r) end, "already freed")
  H.eq(lib.helper_call_cb_j573(), 0, "C pointer two packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/573_j4_ffi_packed_mixed_pointer_two_packed_return ok")
