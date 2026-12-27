-- jit/482_j4_ffi_packed_union_float_bad_return.lua -- bad packed union returns.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/482_j4_ffi_packed_union_float_bad_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/482_j4_ffi_packed_union_float_bad_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J482U { double d; char c; } __attribute__((packed));
union J482V { double d; int i; } __attribute__((packed));
union J482W { double d[2]; char c; } __attribute__((packed));
void helper_set_cb_j481 (union J482U (*)(void));
double helper_call_cb_j481 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("union J482U (void)", function () return 1 end)
lib.helper_set_cb_j481(f)

do
  local r = f()
  H.eq(r.d, 0, "direct number return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "direct number return error")
  H.eq(ffi.callback_error(), nil, "direct error consumed")
end

do
  H.eq(lib.helper_call_cb_j481(), 0, "C number return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "C number return error")
  H.eq(ffi.callback_error(), nil, "C number error consumed")
end

do
  f:set(function () return ffi.new("union J482V", { d = 2.5 }) end)
  H.eq(lib.helper_call_cb_j481(), 2.5, "C same-size union return accepted")
  H.eq(ffi.callback_error(), nil, "no error for same-size union")
end

do
  local w = ffi.new("union J482W")
  w.d[0] = 2.5
  f:set(function () return w end)
  H.eq(lib.helper_call_cb_j481(), 0, "C size-mismatched union return zeroes result")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "C size-mismatched union return error")
  H.eq(ffi.callback_error(), nil, "C size-mismatch error consumed")
end

do
  local u = ffi.new("union J482U")
  u.d = 2.5
  f:set(function () return u end)
  H.eq(lib.helper_call_cb_j481(), 2.5, "C valid union return recovered")
  H.eq(ffi.callback_error(), nil, "no error after recovery")
end

do
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j481(), 0, "C bad return tombstone zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/482_j4_ffi_packed_union_float_bad_return ok")
