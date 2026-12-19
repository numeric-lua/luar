-- jit/304_j4_ffi_packed_function_pointer_coroutine_error.lua -- packed co error.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/304_j4_ffi_packed_function_pointer_coroutine_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/304_j4_ffi_packed_function_pointer_coroutine_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J304P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J304P", {1, 2})
local f = ffi.callback("int (* (struct J304P))(int)", function () return a end)

do
  local co = coroutine.create(function () return f(q)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "packed fn pointer in coroutine")
end

do
  f:set(function () error("e304") end)
  local co = coroutine.wrap(function () return f(q) end)
  H.eq(co(), nil, "erroring packed callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e304", 1, true) ~= nil, "error report") end

do
  f:set(function () return a end)
  local co = coroutine.wrap(function () return f(q)(-4) end)
  H.eq(co(), 4, "recovered packed callback in coroutine")
end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/304_j4_ffi_packed_function_pointer_coroutine_error ok")
