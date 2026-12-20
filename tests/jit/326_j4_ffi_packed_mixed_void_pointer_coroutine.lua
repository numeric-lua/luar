-- jit/326_j4_ffi_packed_mixed_void_pointer_coroutine.lua -- mixed void* co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/326_j4_ffi_packed_mixed_void_pointer_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/326_j4_ffi_packed_mixed_void_pointer_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J326P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J326P", {1, 2})
local f = ffi.callback("void * (int, struct J326P)",
                       function () return arr end)

do
  local co = coroutine.create(function ()
    return ffi.cast("int *", f(1, q))[0]
  end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 7, "mixed packed void* in coroutine")
end

do
  f:set(function () error("e326") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed void* callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e326", 1, true) ~= nil, "error report") end

do
  f:set(function () return arr end)
  local co = coroutine.wrap(function ()
    return ffi.cast("int *", f(1, q))[0]
  end)
  H.eq(co(), 7, "recovered mixed void* in coroutine")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/326_j4_ffi_packed_mixed_void_pointer_coroutine ok")
