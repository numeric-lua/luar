-- jit/484_j4_ffi_packed_union_float_coroutine.lua -- union floats in coroutine.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/484_j4_ffi_packed_union_float_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/484_j4_ffi_packed_union_float_coroutine: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J484U { double d; char c; } __attribute__((packed));
void helper_set_cb_j481 (union J484U (*)(void));
double helper_call_cb_j481 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make (v)
  return function ()
    local u = ffi.new("union J484U")
    u.d = v
    return u
  end
end

local f = ffi.callback("union J484U (void)", make(2.5))
lib.helper_set_cb_j481(f)

do
  local co = coroutine.create(function () return lib.helper_call_cb_j481() end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 2.5, "C packed union return in coroutine")
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  local msg = "u484\0e"
  f:set(function () error(msg, 0) end)
  local co = coroutine.create(function () return lib.helper_call_cb_j481() end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine error resume")
  H.eq(r, 0, "C packed union NUL error zeroes result")
  local e = ffi.callback_error()
  H.eq(#e, 6, "coroutine packed union NUL length")
  H.eq(e, msg, "coroutine packed union NUL kept")
  H.eq(ffi.callback_error(), nil, "coroutine error consumed")
end

do
  f:set(make(3.5))
  H.eq(lib.helper_call_cb_j481(), 3.5, "C packed union recovered after coroutine")
end

do
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j481(), 0, "C packed union tombstone after coroutine")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/484_j4_ffi_packed_union_float_coroutine ok")
