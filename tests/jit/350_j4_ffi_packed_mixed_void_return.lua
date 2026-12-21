-- jit/350_j4_ffi_packed_mixed_void_return.lua -- mixed packed void callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/350_j4_ffi_packed_mixed_void_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/350_j4_ffi_packed_mixed_void_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J350P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J350P", {1, 2})
local hits = 0
local f = ffi.callback("void (int, struct J350P)", function ()
  hits = hits + 1
end)

do
  H.eq(select("#", f(1, q)), 0, "mixed packed void returns nothing")
  H.eq(hits, 1, "side effect runs")
end

do
  f:set(function () hits = hits + 2 end)
  H.eq(select("#", f(1, q)), 0, "updated mixed void returns nothing")
  H.eq(hits, 3, "updated receiver side effect")
end

do
  f:set(function () error("e350") end)
  H.eq(select("#", f(1, q)), 0, "erroring mixed void returns nothing")
  H.check(ffi.callback_error():find("e350", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("void (int, struct J350P)",
                         function () hits = hits + 1 end)
  local before = hits
  g(1, q)
  H.eq(hits, before + 1, "new mixed packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/350_j4_ffi_packed_mixed_void_return ok")
