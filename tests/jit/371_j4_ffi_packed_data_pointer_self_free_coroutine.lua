-- jit/371_j4_ffi_packed_data_pointer_self_free_coroutine.lua -- data ptr co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/371_j4_ffi_packed_data_pointer_self_free_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/371_j4_ffi_packed_data_pointer_self_free_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J371P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J371P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("int * (int, struct J371P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
  return arr
end)

do
  local co = coroutine.create(function () return f(1, q) end)
  local ok, ret = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(ret, nil, "rejected self-free yields NULL")
  H.eq(hits, 1, "receiver ran")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active in coroutine")
end

do
  local co = coroutine.wrap(function () return f(1, q)[0] end)
  H.eq(co(), 7, "callback remains usable after rejection")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int * (int, struct J371P)", function () return arr + 1 end)
  local co = coroutine.wrap(function () return g(1, q)[0] end)
  H.eq(co(), 8, "new packed data pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/371_j4_ffi_packed_data_pointer_self_free_coroutine ok")
