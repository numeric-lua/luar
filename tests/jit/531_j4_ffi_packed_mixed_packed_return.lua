-- jit/531_j4_ffi_packed_mixed_packed_return.lua -- mixed packed return shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/531_j4_ffi_packed_mixed_packed_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/531_j4_ffi_packed_mixed_packed_return: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J531P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.new("struct J531P", { 1, 2 })
local b = ffi.new("struct J531P", { 3, 4 })
local c = ffi.new("struct J531P", { 5, 6 })

do
  local f = ffi.callback("struct J531P (int, struct J531P, struct J531P)",
                         function (k, x, y)
                           return ffi.new("struct J531P",
                                          { x.c + y.c, x.i + y.i + k })
                         end)
  local r = f(10, a, b)
  H.eq(r.c, 4, "direct mixed two packed return c")
  H.eq(r.i, 16, "direct mixed two packed return i")
  f:free()
end

do
  local f = ffi.callback(
    "struct J531P (int, struct J531P, struct J531P, struct J531P)",
    function (k, x, y, z)
      return ffi.new("struct J531P",
                     { x.c + y.c + z.c, x.i + y.i + z.i + k })
    end)
  local r = f(10, a, b, c)
  H.eq(r.c, 9, "direct mixed three packed return c")
  H.eq(r.i, 22, "direct mixed three packed return i")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after mixed return shapes")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/531_j4_ffi_packed_mixed_packed_return ok")
