-- jit/579_j4_ffi_packed_two_args_long_long_return.lua -- 64-bit packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/579_j4_ffi_packed_two_args_long_long_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/579_j4_ffi_packed_two_args_long_long_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J579P { char c; int i; } __attribute__((packed));
void helper_set_cb_j579 (long long (*)(struct J579P, struct J579P));
long long helper_call_cb_j579 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b)
    return 4294967296 + a.i + b.i
  end
end

local a = ffi.new("struct J579P", { 1, 2 })
local b = ffi.new("struct J579P", { 3, 4 })
local f = ffi.callback("long long (struct J579P, struct J579P)", make())
lib.helper_set_cb_j579(f)

do H.eq(f(a, b), 4294967302, "direct two packed long long return") end
do H.eq(lib.helper_call_cb_j579(), 4294967302, "C two packed long long return") end

do
  local msg = "l579\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j579(), 0, "C two packed long long error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "two packed long long NUL length")
  H.eq(e, msg, "two packed long long NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j579(), 4294967302, "C two packed long long recovered")
  f:free()
  H.raises(function () return f(a, b) end, "already freed")
  H.eq(lib.helper_call_cb_j579(), 0, "C two packed long long tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/579_j4_ffi_packed_two_args_long_long_return ok")
