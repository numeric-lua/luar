-- jit/366_j4_ffi_packed_three_void_self_free.lua -- self-free 3 packed void.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/366_j4_ffi_packed_three_void_self_free: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/366_j4_ffi_packed_three_void_self_free: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J366P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J366P", {1, 2})
local q2 = ffi.new("struct J366P", {3, 4})
local q3 = ffi.new("struct J366P", {5, 6})
local hits = 0
local tried = false
local f
f = ffi.callback("void (struct J366P, struct J366P, struct J366P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
end)

do
  H.eq(select("#", f(q1, q2, q3)), 0, "self-free returns nothing")
  H.eq(hits, 1, "receiver ran")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  H.eq(select("#", f(q1, q2, q3)), 0, "callback remains usable")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("void (struct J366P, struct J366P, struct J366P)",
                         function () hits = hits + 1 end)
  local before = hits
  g(q1, q2, q3)
  H.eq(hits, before + 1, "new three-packed void callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/366_j4_ffi_packed_three_void_self_free ok")
