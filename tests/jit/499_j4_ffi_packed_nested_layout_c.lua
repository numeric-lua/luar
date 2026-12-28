-- jit/499_j4_ffi_packed_nested_layout_c.lua -- nested non-natural packed field.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/499_j4_ffi_packed_nested_layout_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/499_j4_ffi_packed_nested_layout_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J499I { char c; int i; } __attribute__((packed));
struct J499O { struct J499I s; } __attribute__((packed));
int helper_j499_sum (struct J499O);
void helper_set_cb_j499 (int (*)(struct J499O));
int helper_call_cb_j499 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local o = ffi.new("struct J499O")
o.s.c = 1
o.s.i = 2

do
  H.eq(ffi.sizeof("struct J499I"), 5, "nested packed inner size")
  H.eq(ffi.sizeof("struct J499O"), 5, "nested packed outer size")
end

do H.eq(lib.helper_j499_sum(o), 3, "C nested packed argument") end

local f = ffi.callback("int (struct J499O)", function (x)
  return x.s.c + x.s.i
end)

do H.eq(f(o), 3, "direct nested packed callback") end

do
  lib.helper_set_cb_j499(f)
  H.eq(lib.helper_call_cb_j499(), 3, "C nested packed callback")
end

do
  local msg = "n499\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j499(), 0, "C nested packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "nested packed NUL length")
  H.eq(e, msg, "nested packed NUL kept")
  f:set(function (x) return x.s.c + x.s.i end)
  H.eq(lib.helper_call_cb_j499(), 3, "C nested packed recovered")
  f:free()
  H.raises(function () return f(o) end, "already freed")
  H.eq(lib.helper_call_cb_j499(), 0, "C nested packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/499_j4_ffi_packed_nested_layout_c ok")
