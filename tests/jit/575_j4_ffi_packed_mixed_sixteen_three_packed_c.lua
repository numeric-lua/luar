-- jit/575_j4_ffi_packed_mixed_sixteen_three_packed_c.lua -- max mixed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/575_j4_ffi_packed_mixed_sixteen_three_packed_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/575_j4_ffi_packed_mixed_sixteen_three_packed_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J575S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J575P { char c; int i; } __attribute__((packed));
void helper_set_cb_j575 (struct J575S (*)(int, struct J575P, struct J575P, struct J575P));
long long helper_call_cb_j575 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, a, b, c)
    return ffi.new("struct J575S", { 1, 2, 3, 4, 5 })
  end
end

local a = ffi.new("struct J575P", { 1, 2 })
local b = ffi.new("struct J575P", { 3, 4 })
local c = ffi.new("struct J575P", { 5, 6 })
local f = ffi.callback(
  "struct J575S (int, struct J575P, struct J575P, struct J575P)", make())
lib.helper_set_cb_j575(f)

do
  local r = f(10, a, b, c)
  H.eq(r.a, 1, "direct max mixed return a")
  H.eq(r.b, 2, "direct max mixed return b")
  H.eq(r.c, 3, "direct max mixed return c")
  H.eq(r.d, 4, "direct max mixed return d")
  H.eq(r.e, 5, "direct max mixed return e")
end

do H.eq(lib.helper_call_cb_j575(), 15, "C max mixed packed return") end

do
  local msg = "w575\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j575(), 0, "C max mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "max mixed NUL length")
  H.eq(e, msg, "max mixed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j575(), 15, "C max mixed recovered")
  f:free()
  H.raises(function () return f(10, a, b, c) end, "already freed")
  H.eq(lib.helper_call_cb_j575(), 0, "C max mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/575_j4_ffi_packed_mixed_sixteen_three_packed_c ok")
