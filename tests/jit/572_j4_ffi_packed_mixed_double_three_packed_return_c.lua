-- jit/572_j4_ffi_packed_mixed_double_three_packed_return_c.lua -- 4 args mixed.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/572_j4_ffi_packed_mixed_double_three_packed_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/572_j4_ffi_packed_mixed_double_three_packed_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J572P { char c; int i; } __attribute__((packed));
void helper_set_cb_j572 (struct J572P (*)(double, struct J572P, struct J572P, struct J572P));
int helper_call_cb_j572 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (d, a, b, c)
    return ffi.new("struct J572P", { a.c + b.c + c.c,
                                     a.i + b.i + c.i + d * 2 })
  end
end

local a = ffi.new("struct J572P", { 1, 2 })
local b = ffi.new("struct J572P", { 3, 4 })
local c = ffi.new("struct J572P", { 5, 6 })
local f = ffi.callback(
  "struct J572P (double, struct J572P, struct J572P, struct J572P)", make())
lib.helper_set_cb_j572(f)

do
  local r = f(3.5, a, b, c)
  H.eq(r.c, 9, "direct mixed double three packed return c")
  H.eq(r.i, 19, "direct mixed double three packed return i")
end

do H.eq(lib.helper_call_cb_j572(), 28, "C mixed double three packed return") end

do
  local msg = "x572\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j572(), 0, "C mixed double three packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed double three packed NUL length")
  H.eq(e, msg, "mixed double three packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j572(), 28, "C mixed double three packed recovered")
  f:free()
  H.raises(function () return f(3.5, a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j572(), 0, "C mixed double three packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/572_j4_ffi_packed_mixed_double_three_packed_return_c ok")
