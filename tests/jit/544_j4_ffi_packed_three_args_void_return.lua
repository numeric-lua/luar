-- jit/544_j4_ffi_packed_three_args_void_return.lua -- three packed void.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/544_j4_ffi_packed_three_args_void_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/544_j4_ffi_packed_three_args_void_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J544P { char c; int i; } __attribute__((packed));
void helper_set_cb_j544 (void (*)(struct J544P, struct J544P, struct J544P));
void helper_call_cb_j544 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local count = 0
local sum = 0
local function make ()
  return function (a, b, c)
    count = count + 1
    sum = sum + a.c + a.i + b.c + b.i + c.c + c.i
  end
end

local a = ffi.new("struct J544P", { 1, 2 })
local b = ffi.new("struct J544P", { 3, 4 })
local c = ffi.new("struct J544P", { 5, 6 })
local f = ffi.callback("void (struct J544P, struct J544P, struct J544P)", make())
lib.helper_set_cb_j544(f)

do
  H.eq(f(a, b, c), nil, "direct three packed void nil")
  H.eq(count, 1, "direct three packed void count")
  H.eq(sum, 21, "direct three packed void sum")
end

do
  lib.helper_call_cb_j544()
  H.eq(count, 2, "C three packed void count")
  H.eq(sum, 42, "C three packed void sum")
end

do
  local msg = "u544\0e"
  f:set(function () error(msg, 0) end)
  lib.helper_call_cb_j544()
  local e = ffi.callback_error()
  H.eq(#e, 6, "three packed void NUL length")
  H.eq(e, msg, "three packed void NUL kept")
  H.eq(count, 2, "three packed void error count")
end

do
  f:set(make())
  lib.helper_call_cb_j544()
  H.eq(count, 3, "C three packed void recovered count")
  H.eq(sum, 63, "C three packed void recovered sum")
  f:free()
  H.raises(function () return f(a, b, c) end, "already freed")
  lib.helper_call_cb_j544()
  H.eq(count, 3, "C three packed void tombstone count")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/544_j4_ffi_packed_three_args_void_return ok")
