-- jit/473_j4_ffi_packed_mixed_three_void_error_c.lua -- void non-string errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/473_j4_ffi_packed_mixed_three_void_error_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/473_j4_ffi_packed_mixed_three_void_error_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J473P { char c; int i; } __attribute__((packed));
void helper_set_cb_j455 (void (*)(struct J473P, struct J473P, struct J473P, int));
void helper_call_cb_j455 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J473P", {1, 2})
local q2 = ffi.new("struct J473P", {3, 4})
local q3 = ffi.new("struct J473P", {5, 6})
local f = ffi.callback("void (struct J473P, struct J473P, struct J473P, int)", function ()
  error({ code = 1 })
end)

do
  H.eq(f(q1, q2, q3, 7), nil, "direct void table error returns nothing")
  H.eq(ffi.callback_error(), "callback error", "direct void table fallback")
  H.eq(ffi.callback_error(), nil, "direct void error consumed")
end

do
  lib.helper_set_cb_j455(f)
  lib.helper_call_cb_j455()
  H.eq(ffi.callback_error(), "callback error", "C void table fallback")
end

do
  f:set(function () error(nil) end)
  H.eq(f(q1, q2, q3, 7), nil, "void nil error returns nothing")
  H.eq(ffi.callback_error(), "<no error object>", "void nil error object text")
end

do
  f:set(function () error(42) end)
  H.eq(f(q1, q2, q3, 7), nil, "void number error returns nothing")
  H.eq(ffi.callback_error(), "42", "void number error stringified")
end

do
  f:set(function () error(true) end)
  H.eq(f(q1, q2, q3, 7), nil, "void boolean error returns nothing")
  H.eq(ffi.callback_error(), "callback error", "void boolean fallback")
end

f:free()
do
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/473_j4_ffi_packed_mixed_three_void_error_c ok")
