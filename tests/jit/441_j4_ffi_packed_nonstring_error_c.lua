-- jit/441_j4_ffi_packed_nonstring_error_c.lua -- non-string callback errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/441_j4_ffi_packed_nonstring_error_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/441_j4_ffi_packed_nonstring_error_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J441P { char c; int i; } __attribute__((packed));
int helper_cb_j441 (int (*)(struct J441P, struct J441P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J441P", {1, 2})
local q2 = ffi.new("struct J441P", {3, 4})
local f = ffi.callback("int (struct J441P, struct J441P, int)", function ()
  error({ code = 1 })
end)

do H.eq(f(q1, q2, 5), 0, "table error returns zero") end
do H.eq(ffi.callback_error(), "callback error", "table error fallback") end
do H.eq(ffi.callback_error(), nil, "consumed once") end

do
  f:set(function () error(nil) end)
  H.eq(f(q1, q2, 5), 0, "nil error returns zero")
  H.eq(ffi.callback_error(), "<no error object>", "nil error object text")
end

do
  f:set(function () error(42) end)
  H.eq(f(q1, q2, 5), 0, "number error returns zero")
  H.eq(ffi.callback_error(), "42", "number error is stringified")
end

do
  f:set(function () error(true) end)
  H.eq(f(q1, q2, 5), 0, "boolean error returns zero")
  H.eq(ffi.callback_error(), "callback error", "boolean error fallback")
end

do
  f:set(function () error({ code = 2 }) end)
  H.eq(lib.helper_cb_j441(f), 0, "C sees zero on table error")
  H.eq(ffi.callback_error(), "callback error", "C table error fallback")
end

f:free()
do
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/441_j4_ffi_packed_nonstring_error_c ok")
