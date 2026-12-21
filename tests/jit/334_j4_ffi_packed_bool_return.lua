-- jit/334_j4_ffi_packed_bool_return.lua -- packed callback bool return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/334_j4_ffi_packed_bool_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/334_j4_ffi_packed_bool_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J334P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J334P", {1, 2})
local f = ffi.callback("_Bool (struct J334P)", function () return false end)

do
  H.eq(f(q), 0, "false becomes numeric 0")
  H.eq(type(f(q)), "number", "packed bool direct returns number")
end

do
  f:set(function () return true end)
  H.eq(f(q), 1, "true becomes numeric 1")
end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, 10, "packed bool loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("_Bool (struct J334P)", function () return false end)
  H.eq(g(q), 0, "new packed bool callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/334_j4_ffi_packed_bool_return ok")
