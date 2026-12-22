-- jit/373_j4_ffi_packed_three_void_self_free_coroutine.lua -- 3 packed co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/373_j4_ffi_packed_three_void_self_free_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/373_j4_ffi_packed_three_void_self_free_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J373P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J373P", {1, 2})
local q2 = ffi.new("struct J373P", {3, 4})
local q3 = ffi.new("struct J373P", {5, 6})
local hits = 0
local tried = false
local f
f = ffi.callback("void (struct J373P, struct J373P, struct J373P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
end)

do
  local co = coroutine.create(function () f(q1, q2, q3) end)
  local ok = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(hits, 1, "receiver ran")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active in coroutine")
end

do
  local co = coroutine.wrap(function () f(q1, q2, q3) end)
  co()
  H.eq(hits, 2, "callback remains usable after rejection")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "void (struct J373P, struct J373P, struct J373P)",
    function () hits = hits + 1 end)
  local before = hits
  g(q1, q2, q3)
  H.eq(hits, before + 1, "new three-packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/373_j4_ffi_packed_three_void_self_free_coroutine ok")
