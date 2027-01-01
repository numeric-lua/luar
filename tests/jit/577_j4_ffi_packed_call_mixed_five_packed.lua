-- jit/577_j4_ffi_packed_call_mixed_five_packed.lua -- five packed + scalar call.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/577_j4_ffi_packed_call_mixed_five_packed: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/577_j4_ffi_packed_call_mixed_five_packed: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J577S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J577P { char c; int i; } __attribute__((packed));
struct J577S helper_j577_make (int, struct J577P, struct J577P, struct J577P,
                               struct J577P, struct J577P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.new("struct J577P", { 1, 2 })
local b = ffi.new("struct J577P", { 3, 4 })
local c = ffi.new("struct J577P", { 5, 6 })
local d = ffi.new("struct J577P", { 7, 8 })
local e = ffi.new("struct J577P", { 9, 10 })

do
  H.eq(ffi.sizeof("struct J577S"), 16, "five packed call return size")
  local r = lib.helper_j577_make(10, a, b, c, d, e)
  H.eq(r.a, 25, "C five packed call a")
  H.eq(r.b, 40, "C five packed call b")
end

do
  local r = lib.helper_j577_make(10, a, b, c, d, e)
  H.eq(r.c, 3, "C five packed call c")
  H.eq(r.d, 4, "C five packed call d")
  H.eq(r.e, 5, "C five packed call e")
end

do
  local co = coroutine.create(function ()
    return lib.helper_j577_make(10, a, b, c, d, e)
  end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r.a, 25, "coroutine five packed a")
  H.eq(r.b, 40, "coroutine five packed b")
  H.eq(r.c, 3, "coroutine five packed c")
  H.eq(r.d, 4, "coroutine five packed d")
  H.eq(r.e, 5, "coroutine five packed e")
end

do
  local sum = 0
  for _ = 1, 20 do
    local r = lib.helper_j577_make(10, a, b, c, d, e)
    sum = sum + r.a + r.b + r.c + r.d + r.e
  end
  H.eq(sum, 20 * 77, "repeated five packed call result")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after five packed call")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/577_j4_ffi_packed_call_mixed_five_packed ok")
