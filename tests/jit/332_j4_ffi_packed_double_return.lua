-- jit/332_j4_ffi_packed_double_return.lua -- packed callback double return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/332_j4_ffi_packed_double_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/332_j4_ffi_packed_double_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J332P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J332P", {1, 2})
local f = ffi.callback("double (struct J332P)",
                       function (s) return s.i * 0.5 end)

do H.eq(f(q), 1.0, "packed double return") end

do
  local s = 0.0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, 10.0, "packed double loop")
end

do
  f:set(function (s) return s.c * 2.0 end)
  local s = 0.0
  for _ = 1, 5 do s = s + f(q) end
  H.eq(s, 10.0, "updated packed double loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("double (struct J332P)",
                         function (s) return s.i + 0.5 end)
  H.eq(g(q), 2.5, "new packed double callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/332_j4_ffi_packed_double_return ok")
