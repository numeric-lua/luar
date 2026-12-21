-- jit/349_j4_ffi_packed_three_args_void_return.lua -- three packed void.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/349_j4_ffi_packed_three_args_void_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/349_j4_ffi_packed_three_args_void_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J349P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J349P", {1, 2})
local q2 = ffi.new("struct J349P", {3, 4})
local q3 = ffi.new("struct J349P", {5, 6})
local hits = 0
local f = ffi.callback(
  "void (struct J349P, struct J349P, struct J349P)",
  function () hits = hits + 1 end)

do
  H.eq(select("#", f(q1, q2, q3)), 0, "three packed void returns nothing")
  H.eq(hits, 1, "side effect runs")
end

do
  f:set(function () hits = hits + 2 end)
  H.eq(select("#", f(q1, q2, q3)), 0, "updated void returns nothing")
  H.eq(hits, 3, "updated receiver side effect")
end

do
  f:set(function () error("e349") end)
  H.eq(select("#", f(q1, q2, q3)), 0, "erroring void returns nothing")
  H.check(ffi.callback_error():find("e349", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "void (struct J349P, struct J349P, struct J349P)",
    function () hits = hits + 1 end)
  local before = hits
  g(q1, q2, q3)
  H.eq(hits, before + 1, "new three packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/349_j4_ffi_packed_three_args_void_return ok")
