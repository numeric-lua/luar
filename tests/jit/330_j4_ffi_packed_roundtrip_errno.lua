-- jit/330_j4_ffi_packed_roundtrip_errno.lua -- packed round-trip + errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/330_j4_ffi_packed_roundtrip_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/330_j4_ffi_packed_roundtrip_errno: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J330P { char c; int i; } __attribute__((packed));
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J330P", {1, 2})
local q2 = ffi.new("struct J330P", {3, 4})
local f = ffi.callback("int (* (struct J330P, struct J330P))(int)", function ()
  ffi.errno(111)
  return lib.helper_id_fn(a)
end)

do
  local co = coroutine.create(function () return f(q1, q2)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "packed round-trip in coroutine")
  H.eq(ffi.errno(), 111, "errno visible")
end

do
  f:set(function () error("e330") end)
  H.eq(f(q1, q2), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e330", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J330P, struct J330P))(int)",
                         function () return lib.helper_id_fn(a) end)
  H.eq(g(q1, q2)(-4), 4, "new packed round-trip callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/330_j4_ffi_packed_roundtrip_errno ok")
