-- jit/506_j4_ffi_packed_natural_return_two_scalars.lua -- two scalar args.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/506_j4_ffi_packed_natural_return_two_scalars: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/506_j4_ffi_packed_natural_return_two_scalars: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J506P16 { long long a; long long b; } __attribute__((packed));
void helper_set_cb_j506 (struct J506P16 (*)(int, int));
long long helper_call_cb_j506 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, h)
    return ffi.new("struct J506P16", { k + 1, h + 2 })
  end
end

local f = ffi.callback("struct J506P16 (int, int)", make())
lib.helper_set_cb_j506(f)

do
  local r = f(5, 7)
  H.eq(r.a, 6, "direct two scalar packed return a")
  H.eq(r.b, 9, "direct two scalar packed return b")
end

do H.eq(lib.helper_call_cb_j506(), 15, "C two scalar packed return") end

do
  local co = coroutine.create(function () return lib.helper_call_cb_j506() end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 15, "coroutine two scalar packed return")
end

do
  local msg = "t506\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j506(), 0, "C two scalar packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "two scalar packed NUL length")
  H.eq(e, msg, "two scalar packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j506(), 15, "C two scalar packed recovered")
  f:free()
  H.raises(function () return f(5, 7) end, "already freed")
  H.eq(lib.helper_call_cb_j506(), 0, "C two scalar packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/506_j4_ffi_packed_natural_return_two_scalars ok")
