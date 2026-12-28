-- jit/494_j4_ffi_packed_bitfield_shapes.lua -- packed bitfield aggregate shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/494_j4_ffi_packed_bitfield_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/494_j4_ffi_packed_bitfield_shapes: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J494P { unsigned a : 3; unsigned b : 5; } __attribute__((packed));
int helper_j494_bits (struct J494P);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J494P")
p.a = 3
p.b = 5

do H.eq(ffi.sizeof("struct J494P"), 1, "packed bitfield size") end

do
  local ok, err = pcall(ffi.callback, "int (struct J494P)",
                        function () return 1 end)
  H.eq(ok, false, "packed bitfield callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed bitfield clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J494P)",
                        function () return 1 end)
  H.eq(ok, false, "packed bitfield cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed bitfield clear cast error")
end

do
  local ok, err = pcall(function () return lib.helper_j494_bits(p) end)
  H.eq(ok, false, "packed bitfield call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "packed bitfield clear call error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after bitfield errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/494_j4_ffi_packed_bitfield_shapes ok")
