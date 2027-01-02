-- jit/580_j4_ffi_packed_three_sixteen_c.lua -- three 16-byte packed args.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/580_j4_ffi_packed_three_sixteen_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/580_j4_ffi_packed_three_sixteen_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J580P { char a; long long b; int c; short d; char e; } __attribute__((packed));
void helper_set_cb_j580 (int (*)(struct J580P, struct J580P, struct J580P));
int helper_call_cb_j580 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function sum (x)
  return x.a + x.b + x.c + x.d + x.e
end
local function make ()
  return function (x, y, z)
    return sum(x) + sum(y) + sum(z)
  end
end

local x = ffi.new("struct J580P", { 1, 2, 3, 4, 5 })
local y = ffi.new("struct J580P", { 10, 20, 30, 40, 50 })
local z = ffi.new("struct J580P", { 100, 200, 300, 400, 50 })
local f = ffi.callback(
  "int (struct J580P, struct J580P, struct J580P)", make())
lib.helper_set_cb_j580(f)

do
  H.eq(ffi.sizeof("struct J580P"), 16, "three sixteen packed size")
  H.eq(f(x, y, z), 1215, "direct three sixteen packed args")
end

do H.eq(lib.helper_call_cb_j580(), 1215, "C three sixteen packed args") end

do
  local msg = "r580\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j580(), 0, "C three sixteen packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "three sixteen packed NUL length")
  H.eq(e, msg, "three sixteen packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j580(), 1215, "C three sixteen packed recovered")
  f:free()
  H.raises(function () return f(x, y, z) end, "already freed")
  H.eq(lib.helper_call_cb_j580(), 0, "C three sixteen packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/580_j4_ffi_packed_three_sixteen_c ok")
