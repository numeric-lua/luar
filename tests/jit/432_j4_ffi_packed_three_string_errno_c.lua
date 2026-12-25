-- jit/432_j4_ffi_packed_three_string_errno_c.lua -- 3 packed string errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/432_j4_ffi_packed_three_string_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/432_j4_ffi_packed_three_string_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J432P { char c; int i; } __attribute__((packed));
int helper_cb_j432 (const char * (*)(struct J432P, struct J432P, struct J432P));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local sp = ffi.cast("const char *", s)
local q1 = ffi.new("struct J432P", {1, 2})
local q2 = ffi.new("struct J432P", {3, 4})
local q3 = ffi.new("struct J432P", {5, 6})
local f = ffi.callback("const char * (struct J432P, struct J432P, struct J432P)", function ()
  ffi.errno(1910)
  return sp
end)

do H.eq(lib.helper_cb_j432(f), 1910, "errno from 3-packed string callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(3030)
    error("e432")
  end)
  H.eq(lib.helper_cb_j432(f), 3030, "errno retained on 3-packed string error")
  H.check(ffi.callback_error():find("e432", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("const char * (struct J432P, struct J432P, struct J432P)", function ()
    ffi.errno(4050)
    return sp
  end)
  H.eq(lib.helper_cb_j432(g), 4050, "new 3-packed string errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/432_j4_ffi_packed_three_string_errno_c ok")
