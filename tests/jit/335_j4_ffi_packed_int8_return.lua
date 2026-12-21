-- jit/335_j4_ffi_packed_int8_return.lua -- packed callback int8 narrowing.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/335_j4_ffi_packed_int8_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/335_j4_ffi_packed_int8_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
typedef signed char j335_i8;
struct J335P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J335P", {1, 2})
local f = ffi.callback("j335_i8 (struct J335P)",
                       function () return 255 end)

do H.eq(f(q), -1, "255 narrows to int8 -1") end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, -10, "packed int8 loop")
end

do
  f:set(function () return 130 end)
  H.eq(f(q), -126, "130 narrows to int8 -126")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("j335_i8 (struct J335P)", function () return 5 end)
  H.eq(g(q), 5, "new packed int8 callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/335_j4_ffi_packed_int8_return ok")
