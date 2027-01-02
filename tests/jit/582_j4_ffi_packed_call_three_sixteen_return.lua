-- jit/582_j4_ffi_packed_call_three_sixteen_return.lua -- max all-packed C call.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/582_j4_ffi_packed_call_three_sixteen_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/582_j4_ffi_packed_call_three_sixteen_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J582P { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J582P helper_j582_make (struct J582P, struct J582P, struct J582P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local x = ffi.new("struct J582P", { 1, 2, 3, 4, 5 })
local y = ffi.new("struct J582P", { 10, 20, 30, 40, 50 })
local z = ffi.new("struct J582P", { 100, 200, 300, 400, 50 })

do
  H.eq(ffi.sizeof("struct J582P"), 16, "all-packed call return size")
  local r = lib.helper_j582_make(x, y, z)
  H.eq(r.a, 111, "C all-packed call a")
  H.eq(r.b, 222, "C all-packed call b")
end

do
  local r = lib.helper_j582_make(x, y, z)
  H.eq(r.c, 333, "C all-packed call c")
  H.eq(r.d, 444, "C all-packed call d")
  H.eq(r.e, 105, "C all-packed call e")
end

do
  local co = coroutine.create(function ()
    return lib.helper_j582_make(x, y, z)
  end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r.a, 111, "coroutine all-packed a")
  H.eq(r.b, 222, "coroutine all-packed b")
  H.eq(r.c, 333, "coroutine all-packed c")
  H.eq(r.d, 444, "coroutine all-packed d")
  H.eq(r.e, 105, "coroutine all-packed e")
end

do
  local sum = 0
  for _ = 1, 20 do
    local r = lib.helper_j582_make(x, y, z)
    sum = sum + r.a + r.b + r.c + r.d + r.e
  end
  H.eq(sum, 20 * 1215, "repeated all-packed call result")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
  local f = ffi.callback("int (int)", function (v) return v + 1 end)
  H.eq(f(1), 2, "valid callback after all-packed call")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/582_j4_ffi_packed_call_three_sixteen_return ok")
