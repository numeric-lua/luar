-- jit/353_j4_ffi_packed_three_void_coroutine.lua -- three packed void co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/353_j4_ffi_packed_three_void_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/353_j4_ffi_packed_three_void_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J353P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J353P", {1, 2})
local q2 = ffi.new("struct J353P", {3, 4})
local q3 = ffi.new("struct J353P", {5, 6})
local hits = 0
local f = ffi.callback(
  "void (struct J353P, struct J353P, struct J353P)",
  function () hits = hits + 1 end)

do
  local co = coroutine.create(function () f(q1, q2, q3) end)
  local ok = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(hits, 1, "side effect runs in coroutine")
end

do
  f:set(function () hits = hits + 2 end)
  local co = coroutine.wrap(function () f(q1, q2, q3) end)
  co()
  H.eq(hits, 3, "updated receiver side effect in coroutine")
end

do
  f:set(function () error("e353") end)
  local co = coroutine.create(function () f(q1, q2, q3) end)
  local ok = coroutine.resume(co)
  H.eq(ok, true, "callback error is contained in coroutine")
  H.eq(hits, 3, "no extra side effect")
  H.check(ffi.callback_error():find("e353", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "void (struct J353P, struct J353P, struct J353P)",
    function () hits = hits + 1 end)
  local before = hits
  g(q1, q2, q3)
  H.eq(hits, before + 1, "new three-packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/353_j4_ffi_packed_three_void_coroutine ok")
