-- jit/327_j4_ffi_packed_mixed_pointer_coroutine_errno.lua -- mixed co errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/327_j4_ffi_packed_mixed_pointer_coroutine_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/327_j4_ffi_packed_mixed_pointer_coroutine_errno: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J327P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J327P", {1, 2})
local f = ffi.callback("int * (int, struct J327P)", function ()
  ffi.errno(99)
  return arr
end)

do
  local co = coroutine.create(function () return f(1, q)[0] end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 7, "mixed packed pointer in coroutine")
  H.eq(ffi.errno(), 99, "errno visible in coroutine context")
end

do
  f:set(function () error("e327") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed pointer callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e327", 1, true) ~= nil, "error report") end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int * (int, struct J327P)", function () return arr end)
  H.eq(g(1, q)[0], 7, "new mixed packed pointer callback")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/327_j4_ffi_packed_mixed_pointer_coroutine_errno ok")
