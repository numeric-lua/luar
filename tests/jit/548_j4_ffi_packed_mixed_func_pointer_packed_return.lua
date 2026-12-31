-- jit/548_j4_ffi_packed_mixed_func_pointer_packed_return.lua -- func ptr return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/548_j4_ffi_packed_mixed_func_pointer_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/548_j4_ffi_packed_mixed_func_pointer_packed_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J548P { char c; int i; } __attribute__((packed));
void helper_set_cb_j548 (struct J548P (*)(int (*)(int), struct J548P));
int helper_call_cb_j548 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (fn, p)
    return ffi.new("struct J548P", { p.c + 1, p.i + fn(p.c) })
  end
end

local p = ffi.new("struct J548P", { 1, 2 })
local lua_fn = function (x) return x * 2 end
local f = ffi.callback("struct J548P (int (*)(int), struct J548P)", make())
lib.helper_set_cb_j548(f)

do
  local r = f(lua_fn, p)
  H.eq(r.c, 2, "direct func ptr mixed return c")
  H.eq(r.i, 4, "direct func ptr mixed return i")
end

do H.eq(lib.helper_call_cb_j548(), 6, "C func ptr mixed packed return") end

do
  local msg = "c548\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j548(), 0, "C func ptr mixed error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "func ptr mixed NUL length")
  H.eq(e, msg, "func ptr mixed NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j548(), 6, "C func ptr mixed recovered")
  f:free()
  H.raises(function () return f(lua_fn, p) end, "already freed")
  H.eq(lib.helper_call_cb_j548(), 0, "C func ptr mixed tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/548_j4_ffi_packed_mixed_func_pointer_packed_return ok")
