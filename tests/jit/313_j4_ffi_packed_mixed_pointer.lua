-- jit/313_j4_ffi_packed_mixed_pointer.lua -- mixed scalar/packed args -> int*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/313_j4_ffi_packed_mixed_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/313_j4_ffi_packed_mixed_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J313P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q = ffi.new("struct J313P", {1, 2})
local f = ffi.callback("int * (int, struct J313P)",
                       function () return arr end)

do H.eq(f(1, q)[0], 7, "mixed args return pointer") end

do
  local s = 0
  for i = 1, 10 do s = s + f(i, q)[0] end
  H.eq(s, 70, "mixed args pointer loop")
end

do
  f:set(function () return nil end)
  H.eq(f(1, q), nil, "mixed args return NULL")
end

do
  f:set(function () error("e313") end)
  H.eq(f(1, q), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e313", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int * (int, struct J313P)",
                         function () return arr + 1 end)
  H.eq(g(1, q)[0], 8, "new mixed packed pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/313_j4_ffi_packed_mixed_pointer ok")
