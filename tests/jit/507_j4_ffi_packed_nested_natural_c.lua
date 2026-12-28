-- jit/507_j4_ffi_packed_nested_natural_c.lua -- packed outer nested natural.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/507_j4_ffi_packed_nested_natural_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/507_j4_ffi_packed_nested_natural_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J507I { int a; int b; };
struct J507O { struct J507I s; } __attribute__((packed));
int helper_j507_sum (struct J507O);
void helper_set_cb_j507 (int (*)(struct J507O));
int helper_call_cb_j507 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local o = ffi.new("struct J507O")
o.s.a = 1
o.s.b = 2

do
  H.eq(ffi.sizeof("struct J507O"), 8, "packed outer with nested natural size")
  H.eq(lib.helper_j507_sum(o), 3, "C nested natural packed argument")
end

local f = ffi.callback("int (struct J507O)", function (x)
  return x.s.a + x.s.b
end)
lib.helper_set_cb_j507(f)

do H.eq(f(o), 3, "direct nested natural packed callback") end
do H.eq(lib.helper_call_cb_j507(), 3, "C nested natural packed callback") end

do
  local msg = "e507\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j507(), 0, "C nested natural packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "nested natural packed NUL length")
  H.eq(e, msg, "nested natural packed NUL kept")
end

do
  f:set(function (x) return x.s.a + x.s.b end)
  H.eq(lib.helper_call_cb_j507(), 3, "C nested natural packed recovered")
  f:free()
  H.raises(function () return f(o) end, "already freed")
  H.eq(lib.helper_call_cb_j507(), 0, "C nested natural packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/507_j4_ffi_packed_nested_natural_c ok")
