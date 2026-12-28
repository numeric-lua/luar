-- jit/490_j4_ffi_packed_natural_return_callback.lua -- natural packed return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/490_j4_ffi_packed_natural_return_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/490_j4_ffi_packed_natural_return_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J490P16 { long long a; long long b; } __attribute__((packed));
void helper_set_cb_j490 (struct J490P16 (*)(void));
long long helper_call_cb_j490 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make (a, b)
  return function ()
    return ffi.new("struct J490P16", { a, b })
  end
end

local f = ffi.callback("struct J490P16 (void)", make(40, 2))
lib.helper_set_cb_j490(f)

do
  local r = f()
  H.eq(r.a, 40, "direct natural packed return a")
  H.eq(r.b, 2, "direct natural packed return b")
end
do
  H.eq(lib.helper_call_cb_j490(), 42, "C natural packed return")
end

do
  f:set(function ()
    f:set(make(50, 3))
    return ffi.new("struct J490P16", { 40, 2 })
  end)
  H.eq(lib.helper_call_cb_j490(), 42, "C natural packed active set old")
  H.eq(lib.helper_call_cb_j490(), 53, "C natural packed active set new")
end

do
  local msg = "r490\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j490(), 0, "C natural packed return error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "natural packed return NUL length")
  H.eq(e, msg, "natural packed return NUL kept")
end

do
  f:set(make(40, 2))
  H.eq(lib.helper_call_cb_j490(), 42, "C natural packed return recovered")
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j490(), 0, "C natural packed return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/490_j4_ffi_packed_natural_return_callback ok")
