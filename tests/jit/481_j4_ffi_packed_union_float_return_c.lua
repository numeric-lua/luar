-- jit/481_j4_ffi_packed_union_float_return_c.lua -- packed float union return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/481_j4_ffi_packed_union_float_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/481_j4_ffi_packed_union_float_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J481U { double d; char c; } __attribute__((packed));
void helper_set_cb_j481 (union J481U (*)(void));
double helper_call_cb_j481 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make (v)
  return function ()
    local u = ffi.new("union J481U")
    u.d = v
    return u
  end
end

local f = ffi.callback("union J481U (void)", make(2.5))
lib.helper_set_cb_j481(f)

do H.eq(f().d, 2.5, "direct packed float union return") end
do H.eq(lib.helper_call_cb_j481(), 2.5, "C packed float union return") end

do
  f:set(make(3.5))
  H.eq(lib.helper_call_cb_j481(), 3.5, "C packed float union replacement")
end

do
  local msg = "r481\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j481(), 0, "C packed float union error zeroes result")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed float union return NUL length")
  H.eq(e, msg, "packed float union return NUL kept")
end

do
  f:set(make(4.5))
  H.eq(lib.helper_call_cb_j481(), 4.5, "C packed float union recovered")
end

do
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j481(), 0, "C packed float union return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/481_j4_ffi_packed_union_float_return_c ok")
