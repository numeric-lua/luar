-- jit/492_j4_ffi_packed_natural_sixteen_calls.lua -- 16-byte natural packed calls.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/492_j4_ffi_packed_natural_sixteen_calls: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/492_j4_ffi_packed_natural_sixteen_calls: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J492P16 { long long a; long long b; } __attribute__((packed));
long long helper_j492_call (int, struct J492P16);
long long helper_j492_two (int, struct J492P16, struct J492P16);
struct J492P16 helper_j492_make (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J492P16", { 40, 2 })

do H.eq(lib.helper_j492_call(5, p), 47, "scalar plus 16-byte packed arg") end
do H.eq(lib.helper_j492_two(5, p, p), 89, "scalar plus two 16-byte packed args") end

do
  local r = lib.helper_j492_make(5)
  H.eq(r.a, 6, "16-byte packed return a")
  H.eq(r.b, 7, "16-byte packed return b")
end

do
  local co = coroutine.create(function () return lib.helper_j492_call(5, p) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 47, "coroutine 16-byte packed call")
end

do H.eq(ffi.callback_error(), nil, "no callback error after 16-byte calls") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/492_j4_ffi_packed_natural_sixteen_calls ok")
