-- jit/365_j4_ffi_packed_mixed_void_self_free.lua -- self-free mixed void cb.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/365_j4_ffi_packed_mixed_void_self_free: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/365_j4_ffi_packed_mixed_void_self_free: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J365P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J365P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("void (int, struct J365P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
end)

do
  H.eq(select("#", f(1, q)), 0, "self-free mixed void returns nothing")
  H.eq(hits, 1, "receiver ran")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  H.eq(select("#", f(1, q)), 0, "callback remains usable")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("void (int, struct J365P)",
                         function () hits = hits + 1 end)
  local before = hits
  g(1, q)
  H.eq(hits, before + 1, "new mixed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/365_j4_ffi_packed_mixed_void_self_free ok")
