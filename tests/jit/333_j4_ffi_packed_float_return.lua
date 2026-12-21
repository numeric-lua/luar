-- jit/333_j4_ffi_packed_float_return.lua -- packed callback float return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/333_j4_ffi_packed_float_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/333_j4_ffi_packed_float_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J333P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J333P", {1, 2})
local rounded = tonumber(ffi.cast("float", 0.1))
local f = ffi.callback("float (struct J333P)",
                       function () return 0.1 end)

do H.eq(f(q), rounded, "packed float rounding") end

do
  local c = 0
  for _ = 1, 10 do if f(q) == rounded then c = c + 1 end end
  H.eq(c, 10, "packed float loop")
end

do
  f:set(function (s) return s.i * 0.5 end)
  H.eq(f(q), 1.0, "updated packed float receiver")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("float (struct J333P)",
                         function (s) return s.i + 0.5 end)
  H.eq(g(q), 2.5, "new packed float callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/333_j4_ffi_packed_float_return ok")
