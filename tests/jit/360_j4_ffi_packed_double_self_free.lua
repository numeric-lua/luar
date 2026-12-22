-- jit/360_j4_ffi_packed_double_self_free.lua -- self-free packed double cb.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/360_j4_ffi_packed_double_self_free: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/360_j4_ffi_packed_double_self_free: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J360P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J360P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("double (int, struct J360P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
  return 7.5
end)

do
  local v = f(1, q)
  H.eq(v, 0, "rejected self-free yields zero")
  H.eq(math.type(v), "float", "zero is a float")
  H.eq(hits, 1, "receiver started")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  H.eq(f(1, q), 7.5, "callback remains usable after rejection")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("double (int, struct J360P)", function () return 3.5 end)
  H.eq(g(1, q), 3.5, "new packed double callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/360_j4_ffi_packed_double_self_free ok")
