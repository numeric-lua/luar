-- jit/345_j4_ffi_packed_int_error.lua -- erroring packed int callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/345_j4_ffi_packed_int_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/345_j4_ffi_packed_int_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J345P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J345P", {1, 2})
local f = ffi.callback("int (struct J345P)", function () return 5 end)

do H.eq(f(q), 5, "initial packed int") end

do
  f:set(function () error("e345") end)
  H.eq(f(q), 0, "erroring packed int returns 0")
  H.check(ffi.callback_error():find("e345", 1, true) ~= nil, "error report")
end

do
  f:set(function () return 7 end)
  H.eq(f(q), 7, "recovered packed int")
end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int (struct J345P)", function () return 3 end)
  H.eq(g(q), 3, "new packed int callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/345_j4_ffi_packed_int_error ok")
