-- jit/343_j4_ffi_packed_enum_return.lua -- packed callback enum return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/343_j4_ffi_packed_enum_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/343_j4_ffi_packed_enum_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
enum J343E { J343_A = 1, J343_B = 2 };
struct J343P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J343P", {1, 2})
local f = ffi.callback("enum J343E (struct J343P)",
                       function () return ffi.cast("enum J343E", 99) end)

do H.eq(f(q), 99, "enum packed return") end

do
  local s = 0
  for _ = 1, 10 do s = s + f(q) end
  H.eq(s, 990, "packed enum loop")
end

do
  f:set(function () return ffi.cast("enum J343E", -1) end)
  H.eq(f(q), 4294967295, "updated enum receiver")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("enum J343E (struct J343P)",
                         function () return ffi.cast("enum J343E", 2) end)
  H.eq(g(q), 2, "new packed enum callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/343_j4_ffi_packed_enum_return ok")
