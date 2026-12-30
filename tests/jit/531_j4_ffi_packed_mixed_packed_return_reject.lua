-- jit/531_j4_ffi_packed_mixed_packed_return_reject.lua -- mixed return shape.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/531_j4_ffi_packed_mixed_packed_return_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/531_j4_ffi_packed_mixed_packed_return_reject: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J531P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback, "struct J531P (int, struct J531P, struct J531P)",
                        function () return ffi.new("struct J531P", {1, 2}) end)
  H.eq(ok, false, "mixed two-packed return rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "mixed two-packed return clear error")
end

do
  local ok, err = pcall(ffi.callback,
                        "struct J531P (int, struct J531P, struct J531P, struct J531P)",
                        function () return ffi.new("struct J531P", {1, 2}) end)
  H.eq(ok, false, "mixed three-packed return rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "mixed three-packed return clear error")
end

do
  local ok, err = pcall(ffi.cast,
                        "struct J531P (*)(int, struct J531P, struct J531P, struct J531P)",
                        function () return ffi.new("struct J531P", {1, 2}) end)
  H.eq(ok, false, "mixed three-packed return cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "mixed three-packed return cast clear error")
end

do
  local a = ffi.new("struct J531P", { 1, 2 })
  local b = ffi.new("struct J531P", { 3, 4 })
  local c = ffi.new("struct J531P", { 5, 6 })
  local f = ffi.callback("int (int, struct J531P, struct J531P, struct J531P)",
                         function (k, x, y, z)
                           return k + x.c + x.i + y.c + y.i + z.c + z.i
                         end)
  H.eq(f(10, a, b, c), 31, "mixed scalar return still accepted")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after mixed return errors")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/531_j4_ffi_packed_mixed_packed_return_reject ok")
