-- jit/581_j4_ffi_packed_three_sixteen_return_c.lua -- max all-packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/581_j4_ffi_packed_three_sixteen_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/581_j4_ffi_packed_three_sixteen_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J581P { char a; long long b; int c; short d; char e; } __attribute__((packed));
void helper_set_cb_j581 (struct J581P (*)(struct J581P, struct J581P, struct J581P));
long long helper_call_cb_j581 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (x, y, z)
    return ffi.new("struct J581P", { x.a + y.a + z.a,
                                     x.b + y.b + z.b,
                                     x.c + y.c + z.c,
                                     x.d + y.d + z.d,
                                     x.e + y.e + z.e })
  end
end

local x = ffi.new("struct J581P", { 1, 2, 3, 4, 5 })
local y = ffi.new("struct J581P", { 10, 20, 30, 40, 50 })
local z = ffi.new("struct J581P", { 100, 200, 300, 400, 50 })
local f = ffi.callback(
  "struct J581P (struct J581P, struct J581P, struct J581P)", make())
lib.helper_set_cb_j581(f)

do
  local r = f(x, y, z)
  H.eq(r.a, 111, "direct max all-packed return a")
  H.eq(r.b, 222, "direct max all-packed return b")
  H.eq(r.c, 333, "direct max all-packed return c")
  H.eq(r.d, 444, "direct max all-packed return d")
  H.eq(r.e, 105, "direct max all-packed return e")
end

do H.eq(lib.helper_call_cb_j581(), 1215, "C max all-packed return") end

do
  local msg = "v581\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j581(), 0, "C max all-packed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "max all-packed NUL length")
  H.eq(e, msg, "max all-packed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j581(), 1215, "C max all-packed recovered")
  f:free()
  H.raises(function () return f(x, y, z) end, "already freed")
  H.eq(lib.helper_call_cb_j581(), 0, "C max all-packed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/581_j4_ffi_packed_three_sixteen_return_c ok")
