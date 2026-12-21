-- jit/339_j4_ffi_packed_int32_return.lua -- packed callback int32 narrowing.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/339_j4_ffi_packed_int32_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/339_j4_ffi_packed_int32_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
typedef int j339_i32;
struct J339P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J339P", {1, 2})
local f = ffi.callback("j339_i32 (struct J339P)",
                       function () return 4294967290 end)

do H.eq(f(q), -6, "4294967290 narrows to int32 -6") end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, -60, "packed int32 loop")
end

do
  f:set(function () return 2147483648 end)
  H.eq(f(q), -2147483648, "2^31 narrows to int32 min")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("j339_i32 (struct J339P)", function () return 2 end)
  H.eq(g(q), 2, "new packed int32 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/339_j4_ffi_packed_int32_return ok")
