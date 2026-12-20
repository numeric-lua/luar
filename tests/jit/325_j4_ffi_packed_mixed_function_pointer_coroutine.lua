-- jit/325_j4_ffi_packed_mixed_function_pointer_coroutine.lua -- mixed fnptr co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/325_j4_ffi_packed_mixed_function_pointer_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/325_j4_ffi_packed_mixed_function_pointer_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J325P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J325P", {1, 2})
local f = ffi.callback("int (* (int, struct J325P))(int)",
                       function () return a end)

do
  local co = coroutine.create(function () return f(1, q)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "mixed packed fnptr in coroutine")
end

do
  f:set(function () error("e325") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed fnptr callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e325", 1, true) ~= nil, "error report") end

do
  f:set(function () return a end)
  local co = coroutine.wrap(function () return f(1, q)(-4) end)
  H.eq(co(), 4, "recovered mixed fnptr in coroutine")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/325_j4_ffi_packed_mixed_function_pointer_coroutine ok")
