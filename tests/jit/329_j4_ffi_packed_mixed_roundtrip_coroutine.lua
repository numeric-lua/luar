-- jit/329_j4_ffi_packed_mixed_roundtrip_coroutine.lua -- mixed round-trip co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/329_j4_ffi_packed_mixed_roundtrip_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/329_j4_ffi_packed_mixed_roundtrip_coroutine: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J329P { char c; int i; } __attribute__((packed));
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J329P", {1, 2})
local f = ffi.callback("int (* (int, struct J329P))(int)",
                       function () return lib.helper_id_fn(a) end)

do
  local co = coroutine.create(function () return f(1, q)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "mixed round-trip fnptr in coroutine")
end

do
  f:set(function () return lib.helper_id_fn(p) end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "mixed round-trip NULL in coroutine")
end

do
  f:set(function () error("e329") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed round-trip returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e329", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/329_j4_ffi_packed_mixed_roundtrip_coroutine ok")
