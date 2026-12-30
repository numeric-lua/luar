-- jit/528_j4_ffi_packed_three_args_return.lua -- three packed args + return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/528_j4_ffi_packed_three_args_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/528_j4_ffi_packed_three_args_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J528P { char c; int i; } __attribute__((packed));
void helper_set_cb_j528 (struct J528P (*)(struct J528P, struct J528P, struct J528P));
int helper_call_cb_j528 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b, c)
    return ffi.new("struct J528P", { a.c + b.c + c.c,
                                     a.i + b.i + c.i })
  end
end

local a = ffi.new("struct J528P", { 1, 2 })
local b = ffi.new("struct J528P", { 3, 4 })
local c = ffi.new("struct J528P", { 5, 6 })
local f = ffi.callback("struct J528P (struct J528P, struct J528P, struct J528P)", make())
lib.helper_set_cb_j528(f)

do
  local r = f(a, b, c)
  H.eq(r.c, 9, "direct three packed return c")
  H.eq(r.i, 12, "direct three packed return i")
end

do H.eq(lib.helper_call_cb_j528(), 21, "C three packed return") end

do
  local msg = "x528\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j528(), 0, "C three packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "three packed NUL length")
  H.eq(e, msg, "three packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j528(), 21, "C three packed recovered")
  f:free()
  H.raises(function () return f(a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j528(), 0, "C three packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/528_j4_ffi_packed_three_args_return ok")
