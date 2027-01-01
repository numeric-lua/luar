-- jit/576_j4_ffi_packed_call_mixed_sixteen_three_packed.lua -- mixed call max.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/576_j4_ffi_packed_call_mixed_sixteen_three_packed: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/576_j4_ffi_packed_call_mixed_sixteen_three_packed: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J576S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J576P { char c; int i; } __attribute__((packed));
struct J576S helper_j576_make (int, struct J576P, struct J576P, struct J576P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.new("struct J576P", { 1, 2 })
local b = ffi.new("struct J576P", { 3, 4 })
local c = ffi.new("struct J576P", { 5, 6 })

do
  H.eq(ffi.sizeof("struct J576S"), 16, "mixed call return size")
  local r = lib.helper_j576_make(10, a, b, c)
  H.eq(r.a, 9, "C mixed call return a")
  H.eq(r.b, 22, "C mixed call return b")
end

do
  local r = lib.helper_j576_make(10, a, b, c)
  H.eq(r.c, 3, "C mixed call return c")
  H.eq(r.d, 4, "C mixed call return d")
  H.eq(r.e, 5, "C mixed call return e")
end

do
  local co = coroutine.create(function ()
    return lib.helper_j576_make(10, a, b, c)
  end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r.a, 9, "coroutine mixed call a")
  H.eq(r.b, 22, "coroutine mixed call b")
  H.eq(r.c, 3, "coroutine mixed call c")
  H.eq(r.d, 4, "coroutine mixed call d")
  H.eq(r.e, 5, "coroutine mixed call e")
end

do
  local sum = 0
  for _ = 1, 20 do
    local r = lib.helper_j576_make(10, a, b, c)
    sum = sum + r.a + r.b + r.c + r.d + r.e
  end
  H.eq(sum, 20 * 43, "repeated mixed call result")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after mixed call")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/576_j4_ffi_packed_call_mixed_sixteen_three_packed ok")
