-- jit/574_j4_ffi_packed_mixed_sixteen_return_c.lua -- 16-byte mixed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/574_j4_ffi_packed_mixed_sixteen_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/574_j4_ffi_packed_mixed_sixteen_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J574S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J574P { char c; int i; } __attribute__((packed));
void helper_set_cb_j574 (struct J574S (*)(int, struct J574P));
long long helper_call_cb_j574 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return ffi.new("struct J574S", { 1, 2, 3, 4, 5 })
  end
end

local p = ffi.new("struct J574P", { 1, 2 })
local f = ffi.callback("struct J574S (int, struct J574P)", make())
lib.helper_set_cb_j574(f)

do
  H.eq(ffi.sizeof("struct J574S"), 16, "sixteen byte packed size")
  local r = f(10, p)
  H.eq(r.a, 1, "direct sixteen return a")
  H.eq(r.b, 2, "direct sixteen return b")
  H.eq(r.c, 3, "direct sixteen return c")
  H.eq(r.d, 4, "direct sixteen return d")
  H.eq(r.e, 5, "direct sixteen return e")
end

do H.eq(lib.helper_call_cb_j574(), 15, "C sixteen packed return") end

do
  local msg = "s574\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j574(), 0, "C sixteen packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "sixteen packed NUL length")
  H.eq(e, msg, "sixteen packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j574(), 15, "C sixteen packed recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j574(), 0, "C sixteen packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/574_j4_ffi_packed_mixed_sixteen_return_c ok")
