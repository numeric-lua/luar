-- jit/357_j4_ffi_packed_pointer_self_free.lua -- self-free packed ptr callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/357_j4_ffi_packed_pointer_self_free: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/357_j4_ffi_packed_pointer_self_free: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J357P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J357P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("int (* (int, struct J357P))(int)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
  return a
end)

do
  H.eq(f(1, q), nil, "rejected self-free aborts the receiver")
  H.eq(hits, 1, "receiver started")
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  H.eq(f(1, q)(-4), 4, "callback remains usable after rejection")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int (* (int, struct J357P))(int)",
                         function () return a end)
  H.eq(g(1, q)(-5), 5, "new packed pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/357_j4_ffi_packed_pointer_self_free ok")
