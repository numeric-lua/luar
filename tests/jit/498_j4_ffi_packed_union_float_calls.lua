-- jit/498_j4_ffi_packed_union_float_calls.lua -- packed float union calls.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/498_j4_ffi_packed_union_float_calls: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/498_j4_ffi_packed_union_float_calls: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J498U { double d; char c; } __attribute__((packed));
double helper_j498_sum (union J498U);
union J498U helper_j498_make (double);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local u = ffi.new("union J498U")
u.d = 2.5

do H.eq(lib.helper_j498_sum(u), 2.5, "C packed float union arg") end

do
  local r = lib.helper_j498_make(3.5)
  H.eq(r.d, 3.5, "C packed float union return")
end

do
  local co = coroutine.create(function () return lib.helper_j498_sum(u) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 2.5, "coroutine packed float union call")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after union calls")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/498_j4_ffi_packed_union_float_calls ok")
