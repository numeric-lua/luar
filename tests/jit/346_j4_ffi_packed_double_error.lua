-- jit/346_j4_ffi_packed_double_error.lua -- erroring packed double callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/346_j4_ffi_packed_double_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/346_j4_ffi_packed_double_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J346P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J346P", {1, 2})
local f = ffi.callback("double (struct J346P)", function () return 1.5 end)

do H.eq(f(q), 1.5, "initial packed double") end

do
  f:set(function () error("e346") end)
  local v = f(q)
  H.eq(v, 0, "erroring packed double returns 0")
  H.eq(math.type(v), "float", "zero is a float")
  H.check(ffi.callback_error():find("e346", 1, true) ~= nil, "error report")
end

do
  f:set(function () return 2.5 end)
  H.eq(f(q), 2.5, "recovered packed double")
end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("double (struct J346P)", function () return 3.5 end)
  H.eq(g(q), 3.5, "new packed double callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/346_j4_ffi_packed_double_error ok")
