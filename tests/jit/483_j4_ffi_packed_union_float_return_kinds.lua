-- jit/483_j4_ffi_packed_union_float_return_kinds.lua -- union return kinds.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/483_j4_ffi_packed_union_float_return_kinds: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/483_j4_ffi_packed_union_float_return_kinds: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
union J483U { double d; char c; } __attribute__((packed));
struct J483S { double d; };
void helper_set_cb_j481 (union J483U (*)(void));
double helper_call_cb_j481 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("union J483U (void)", function ()
  return ffi.new("struct J483S", { d = 2.5 })
end)
lib.helper_set_cb_j481(f)

do
  local r = f()
  H.eq(r.d, 0, "direct struct return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "direct struct return error")
  H.eq(ffi.callback_error(), nil, "direct struct error consumed")
end

do
  H.eq(lib.helper_call_cb_j481(), 0, "C struct return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "C struct return error")
  H.eq(ffi.callback_error(), nil, "C struct error consumed")
end

do
  f:set(function () return nil end)
  local r = f()
  H.eq(r.d, 0, "direct nil return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "direct nil return error")
end

do
  f:set(function () return { d = 2.5 } end)
  local r = f()
  H.eq(r.d, 0, "direct table return zeroes union")
  H.eq(ffi.callback_error(), "callback returned an incompatible aggregate",
       "direct table return error")
  H.eq(ffi.callback_error(), nil, "direct table error consumed")
end

do
  local u = ffi.new("union J483U")
  u.d = 2.5
  f:set(function () return u end)
  H.eq(lib.helper_call_cb_j481(), 2.5, "C valid union return recovered")
  H.eq(ffi.callback_error(), nil, "no error after recovery")
  f:free()
  H.raises(function () return f() end, "already freed")
  H.eq(lib.helper_call_cb_j481(), 0, "C tombstone zero")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/483_j4_ffi_packed_union_float_return_kinds ok")
