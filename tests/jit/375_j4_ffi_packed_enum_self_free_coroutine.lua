-- jit/375_j4_ffi_packed_enum_self_free_coroutine.lua -- enum self-free co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/375_j4_ffi_packed_enum_self_free_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/375_j4_ffi_packed_enum_self_free_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
enum J375E { J375_A = 1, J375_B = 2 };
struct J375P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J375P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("enum J375E (int, struct J375P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
  return ffi.cast("enum J375E", 99)
end)

do
  local co = coroutine.create(function () return f(1, q) end)
  local ok, ret = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(ret, 0, "rejected self-free yields zero")
  H.eq(hits, 1, "receiver ran")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active in coroutine")
end

do
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), 99, "callback remains usable after rejection")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("enum J375E (int, struct J375P)",
                         function () return ffi.cast("enum J375E", 2) end)
  local co = coroutine.wrap(function () return g(1, q) end)
  H.eq(co(), 2, "new packed enum callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/375_j4_ffi_packed_enum_self_free_coroutine ok")
