-- jit/344_j4_ffi_packed_bool_error.lua -- erroring packed bool callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/344_j4_ffi_packed_bool_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/344_j4_ffi_packed_bool_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J344P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J344P", {1, 2})
local f = ffi.callback("_Bool (struct J344P)", function () return true end)

do H.eq(f(q), 1, "initial packed bool") end

do
  f:set(function () error("e344") end)
  H.eq(f(q), 0, "erroring packed bool returns numeric 0")
  H.check(ffi.callback_error():find("e344", 1, true) ~= nil, "error report")
end

do
  f:set(function () return true end)
  H.eq(f(q), 1, "recovered packed bool")
end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("_Bool (struct J344P)", function () return false end)
  H.eq(g(q), 0, "new packed bool callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/344_j4_ffi_packed_bool_error ok")
