-- jit/328_j4_ffi_packed_roundtrip_coroutine.lua -- packed round-trip co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/328_j4_ffi_packed_roundtrip_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/328_j4_ffi_packed_roundtrip_coroutine: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J328P { char c; int i; } __attribute__((packed));
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J328P", {1, 2})
local q2 = ffi.new("struct J328P", {3, 4})
local f = ffi.callback("int (* (struct J328P, struct J328P))(int)",
                       function () return lib.helper_id_fn(a) end)

do
  local co = coroutine.create(function () return f(q1, q2)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "packed round-trip fnptr in coroutine")
end

do
  f:set(function () return lib.helper_id_fn(p) end)
  local co = coroutine.wrap(function () return f(q1, q2) end)
  H.eq(co(), nil, "packed round-trip NULL in coroutine")
end

do
  f:set(function () error("e328") end)
  local co = coroutine.wrap(function () return f(q1, q2) end)
  H.eq(co(), nil, "erroring packed round-trip returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e328", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/328_j4_ffi_packed_roundtrip_coroutine ok")
