-- jit/331_j4_ffi_packed_mixed_roundtrip_errno.lua -- mixed roundtrip errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/331_j4_ffi_packed_mixed_roundtrip_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/331_j4_ffi_packed_mixed_roundtrip_errno: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J331P { char c; int i; } __attribute__((packed));
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J331P", {1, 2})
local f = ffi.callback("int (* (int, struct J331P))(int)", function ()
  ffi.errno(222)
  return lib.helper_id_fn(a)
end)

do
  local co = coroutine.create(function () return f(1, q)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "mixed round-trip in coroutine")
  H.eq(ffi.errno(), 222, "errno visible")
end

do
  f:set(function () error("e331") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed round-trip returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e331", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int (* (int, struct J331P))(int)",
                         function () return lib.helper_id_fn(a) end)
  H.eq(g(1, q)(-4), 4, "new mixed round-trip callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/331_j4_ffi_packed_mixed_roundtrip_errno ok")
