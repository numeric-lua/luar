-- jit/315_j4_ffi_packed_pointer_coroutine.lua -- packed pointer errors in co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/315_j4_ffi_packed_pointer_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/315_j4_ffi_packed_pointer_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J315P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q1 = ffi.new("struct J315P", {1, 2})
local q2 = ffi.new("struct J315P", {3, 4})
local f = ffi.callback("int * (struct J315P, struct J315P)",
                       function () return arr end)

do
  local co = coroutine.create(function () return f(q1, q2)[0] end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 7, "packed pointer in coroutine")
end

do
  f:set(function () error("e315") end)
  local co = coroutine.wrap(function () return f(q1, q2) end)
  H.eq(co(), nil, "erroring packed pointer callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e315", 1, true) ~= nil, "error report") end

do
  f:set(function () return arr end)
  local co = coroutine.wrap(function () return f(q1, q2)[0] end)
  H.eq(co(), 7, "recovered packed pointer in coroutine")
end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/315_j4_ffi_packed_pointer_coroutine ok")
