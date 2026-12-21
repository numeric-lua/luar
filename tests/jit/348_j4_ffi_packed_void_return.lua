-- jit/348_j4_ffi_packed_void_return.lua -- two packed args, void return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/348_j4_ffi_packed_void_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/348_j4_ffi_packed_void_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J348P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J348P", {1, 2})
local q2 = ffi.new("struct J348P", {3, 4})
local hits = 0
local f = ffi.callback("void (struct J348P, struct J348P)", function ()
  hits = hits + 1
end)

do
  local r = f(q1, q2)
  H.eq(select("#", f(q1, q2)), 0, "packed void callback returns no values")
  H.eq(hits, 2, "side effects run on both calls")
  H.eq(r, nil, "single return is nil")
end

do
  local old = hits
  f:set(function () hits = hits + 2 end)
  H.eq(select("#", f(q1, q2)), 0, "updated void callback returns nothing")
  H.eq(hits, old + 2, "updated receiver side effect")
end

do
  f:set(function () error("e348") end)
  H.eq(select("#", f(q1, q2)), 0, "erroring void callback returns nothing")
  H.check(ffi.callback_error():find("e348", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

do
  local g = ffi.callback("void (struct J348P, struct J348P)",
                         function () hits = hits + 1 end)
  local before = hits
  g(q1, q2)
  H.eq(hits, before + 1, "new packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/348_j4_ffi_packed_void_return ok")
