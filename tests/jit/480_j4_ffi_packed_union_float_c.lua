-- jit/480_j4_ffi_packed_union_float_c.lua -- packed float union via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/480_j4_ffi_packed_union_float_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/480_j4_ffi_packed_union_float_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J480U { double d; char c; } __attribute__((packed));
void helper_set_cb_j480 (int (*)(union J480U));
int helper_call_cb_j480 (double);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (union J480U)", function (u)
  return u.d == 2.5 and 7 or 0
end)
lib.helper_set_cb_j480(f)

do H.eq(lib.helper_call_cb_j480(2.5), 7, "C packed float union callback") end

do
  f:set(function (u) return u.d == 3.5 and 9 or 0 end)
  H.eq(lib.helper_call_cb_j480(3.5), 9, "C packed float union replacement")
end

do
  local msg = "u480\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j480(2.5), 0, "C packed float union error contained")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed float union NUL length")
  H.eq(e, msg, "packed float union NUL kept")
end

do
  f:set(function (u) return u.d == 4.5 and 11 or 0 end)
  H.eq(lib.helper_call_cb_j480(4.5), 11, "C packed float union recovered")
end

do
  f:free()
  H.raises(function () return f(ffi.new("union J480U", { d = 1.5 })) end,
           "already freed")
  H.eq(lib.helper_call_cb_j480(2.5), 0, "C packed float union tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/480_j4_ffi_packed_union_float_c ok")
