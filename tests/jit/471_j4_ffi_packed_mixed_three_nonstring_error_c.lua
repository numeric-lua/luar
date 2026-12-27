-- jit/471_j4_ffi_packed_mixed_three_nonstring_error_c.lua -- non-string errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/471_j4_ffi_packed_mixed_three_nonstring_error_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/471_j4_ffi_packed_mixed_three_nonstring_error_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J471P { char c; int i; } __attribute__((packed));
void helper_set_cb_j453 (int (*)(struct J471P, struct J471P, struct J471P, int));
int helper_call_cb_j453 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J471P", {1, 2})
local q2 = ffi.new("struct J471P", {3, 4})
local q3 = ffi.new("struct J471P", {5, 6})
local f = ffi.callback("int (struct J471P, struct J471P, struct J471P, int)", function ()
  error({ code = 1 })
end)

do
  H.eq(f(q1, q2, q3, 7), 0, "direct table error returns zero")
  H.eq(ffi.callback_error(), "callback error", "direct table fallback")
  H.eq(ffi.callback_error(), nil, "consumed once")
end

do
  lib.helper_set_cb_j453(f)
  H.eq(lib.helper_call_cb_j453(), 0, "C table error returns zero")
  H.eq(ffi.callback_error(), "callback error", "C table fallback")
end

do
  f:set(function () error(nil) end)
  H.eq(f(q1, q2, q3, 7), 0, "nil error returns zero")
  H.eq(ffi.callback_error(), "<no error object>", "nil error object text")
end

do
  f:set(function () error(42) end)
  H.eq(f(q1, q2, q3, 7), 0, "number error returns zero")
  H.eq(ffi.callback_error(), "42", "number error stringified")
end

do
  f:set(function () error(true) end)
  H.eq(f(q1, q2, q3, 7), 0, "boolean error returns zero")
  H.eq(ffi.callback_error(), "callback error", "boolean error fallback")
end

f:free()
do
  H.raises(function () return f(q1, q2, q3, 7) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/471_j4_ffi_packed_mixed_three_nonstring_error_c ok")
