-- jit/356_j4_ffi_packed_void_self_free.lua -- self-free in packed void cb.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/356_j4_ffi_packed_void_self_free: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/356_j4_ffi_packed_void_self_free: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J356P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J356P", {1, 2})
local hits = 0
local f
f = ffi.callback("void (int, struct J356P)", function ()
  hits = hits + 1
  f:free()
end)

do
  H.eq(select("#", f(1, q)), 0, "self-free callback returns nothing")
  H.eq(hits, 1, "receiver ran")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f(1, q)
  H.eq(hits, 2, "callback remains usable after rejected free")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("void (int, struct J356P)",
                         function () hits = hits + 1 end)
  local before = hits
  g(1, q)
  H.eq(hits, before + 1, "new packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/356_j4_ffi_packed_void_self_free ok")
