-- jit/314_j4_ffi_packed_mixed_void_pointer.lua -- mixed args -> void*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/314_j4_ffi_packed_mixed_void_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/314_j4_ffi_packed_mixed_void_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J314P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J314P", {1, 2})
local f = ffi.callback("void * (int, struct J314P)",
                       function () return arr end)

do H.eq(ffi.cast("int *", f(1, q))[0], 7, "mixed args return void*") end

do
  local s = 0
  for i = 1, 10 do s = s + ffi.cast("int *", f(i, q))[0] end
  H.eq(s, 70, "mixed args void* loop")
end

do
  f:set(function () return nil end)
  H.eq(f(1, q), nil, "mixed args return NULL")
end

do
  f:set(function () error("e314") end)
  H.eq(f(1, q), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e314", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("void * (int, struct J314P)",
                         function () return arr + 1 end)
  H.eq(ffi.cast("int *", g(1, q))[0], 8, "new mixed packed void* callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/314_j4_ffi_packed_mixed_void_pointer ok")
