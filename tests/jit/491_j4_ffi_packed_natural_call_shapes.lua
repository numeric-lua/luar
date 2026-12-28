-- jit/491_j4_ffi_packed_natural_call_shapes.lua -- natural packed call shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/491_j4_ffi_packed_natural_call_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/491_j4_ffi_packed_natural_call_shapes: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J491P8 { int a; int b; } __attribute__((packed));
int helper_j491_call (int, struct J491P8);
int helper_j491_two (int, struct J491P8, struct J491P8);
struct J491P8 helper_j491_make (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J491P8", { 40, 2 })

do H.eq(lib.helper_j491_call(5, p), 47, "scalar plus natural packed arg") end
do H.eq(lib.helper_j491_two(5, p, p), 89, "scalar plus two natural packed args") end

do
  local r = lib.helper_j491_make(5)
  H.eq(r.a, 6, "natural packed return scalar arg a")
  H.eq(r.b, 7, "natural packed return scalar arg b")
end

do
  local co = coroutine.create(function () return lib.helper_j491_call(5, p) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 47, "coroutine natural packed call")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error after calls")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/491_j4_ffi_packed_natural_call_shapes ok")
