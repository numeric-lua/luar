-- jit/535_j4_ffi_packed_three_args_scalar_return.lua -- three packed scalar ret.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/535_j4_ffi_packed_three_args_scalar_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/535_j4_ffi_packed_three_args_scalar_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J535P { char c; int i; } __attribute__((packed));
void helper_set_cb_j535 (int (*)(struct J535P, struct J535P, struct J535P));
int helper_call_cb_j535 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b, c)
    return a.c + a.i + b.c + b.i + c.c + c.i
  end
end

local a = ffi.new("struct J535P", { 1, 2 })
local b = ffi.new("struct J535P", { 3, 4 })
local c = ffi.new("struct J535P", { 5, 6 })
local f = ffi.callback("int (struct J535P, struct J535P, struct J535P)", make())
lib.helper_set_cb_j535(f)

do H.eq(f(a, b, c), 21, "direct three packed scalar return") end
do H.eq(lib.helper_call_cb_j535(), 21, "C three packed scalar return") end

do
  local msg = "h535\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j535(), 0, "C three packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "three packed NUL length")
  H.eq(e, msg, "three packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j535(), 21, "C three packed recovered")
  f:free()
  H.raises(function () return f(a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j535(), 0, "C three packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/535_j4_ffi_packed_three_args_scalar_return ok")
