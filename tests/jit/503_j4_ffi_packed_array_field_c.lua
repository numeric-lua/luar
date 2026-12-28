-- jit/503_j4_ffi_packed_array_field_c.lua -- packed struct with array field.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/503_j4_ffi_packed_array_field_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/503_j4_ffi_packed_array_field_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J503A { int a[2]; } __attribute__((packed));
int helper_j503_sum (struct J503A);
void helper_set_cb_j503 (int (*)(struct J503A));
int helper_call_cb_j503 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J503A")
p.a[0] = 1
p.a[1] = 2

do
  H.eq(ffi.sizeof("struct J503A"), 8, "packed array struct size")
  H.eq(lib.helper_j503_sum(p), 3, "C packed array struct arg")
end

local f = ffi.callback("int (struct J503A)", function (x)
  return x.a[0] + x.a[1]
end)
lib.helper_set_cb_j503(f)

do H.eq(f(p), 3, "direct packed array struct callback") end
do H.eq(lib.helper_call_cb_j503(), 3, "C packed array struct callback") end

do
  local msg = "a503\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j503(), 0, "C packed array error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed array NUL length")
  H.eq(e, msg, "packed array NUL kept")
end

do
  f:set(function (x) return x.a[0] + x.a[1] end)
  H.eq(lib.helper_call_cb_j503(), 3, "C packed array recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j503(), 0, "C packed array tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/503_j4_ffi_packed_array_field_c ok")
