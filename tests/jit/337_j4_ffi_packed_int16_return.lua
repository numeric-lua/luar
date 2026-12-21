-- jit/337_j4_ffi_packed_int16_return.lua -- packed callback int16 narrowing.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/337_j4_ffi_packed_int16_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/337_j4_ffi_packed_int16_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
typedef short j337_i16;
struct J337P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J337P", {1, 2})
local f = ffi.callback("j337_i16 (struct J337P)",
                       function () return 65530 end)

do H.eq(f(q), -6, "65530 narrows to int16 -6") end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, -60, "packed int16 loop")
end

do
  f:set(function () return 65535 end)
  H.eq(f(q), -1, "65535 narrows to int16 -1")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("j337_i16 (struct J337P)", function () return 2 end)
  H.eq(g(q), 2, "new packed int16 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/337_j4_ffi_packed_int16_return ok")
