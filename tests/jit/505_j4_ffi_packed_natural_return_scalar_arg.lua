-- jit/505_j4_ffi_packed_natural_return_scalar_arg.lua -- packed return + scalar.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/505_j4_ffi_packed_natural_return_scalar_arg: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/505_j4_ffi_packed_natural_return_scalar_arg: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J505P16 { long long a; long long b; } __attribute__((packed));
void helper_set_cb_j505 (struct J505P16 (*)(int));
long long helper_call_cb_j505 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k)
    return ffi.new("struct J505P16", { k + 1, k + 2 })
  end
end

local f = ffi.callback("struct J505P16 (int)", make())
lib.helper_set_cb_j505(f)

do
  local r = f(5)
  H.eq(r.a, 6, "direct natural packed return a")
  H.eq(r.b, 7, "direct natural packed return b")
end

do H.eq(lib.helper_call_cb_j505(), 13, "C natural packed return scalar arg") end

do
  local msg = "s505\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j505(), 0, "C natural packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "natural packed scalar NUL length")
  H.eq(e, msg, "natural packed scalar NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j505(), 13, "C natural packed scalar recovered")
end

do
  f:free()
  H.raises(function () return f(5) end, "already freed")
  H.eq(lib.helper_call_cb_j505(), 0, "C natural packed scalar tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/505_j4_ffi_packed_natural_return_scalar_arg ok")
