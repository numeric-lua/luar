-- jit/495_j4_ffi_packed_bitfield_more_shapes.lua -- packed bitfield shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/495_j4_ffi_packed_bitfield_more_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/495_j4_ffi_packed_bitfield_more_shapes: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J495P { unsigned a : 3; unsigned b : 5; } __attribute__((packed));
union J495U { unsigned a : 3; unsigned b : 5; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback, "struct J495P (void)",
                        function () end)
  H.eq(ok, false, "packed bitfield return callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed bitfield return clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "struct J495P (*)(void)",
                        function () end)
  H.eq(ok, false, "packed bitfield return cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed bitfield return clear cast error")
end

do
  local fn = ffi.cast("struct J495P (*)(int)", ffi.C.abs)
  local ok, err = pcall(function () return fn(1) end)
  H.eq(ok, false, "packed bitfield return call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "packed bitfield return clear call error")
end

do
  local ok, err = pcall(ffi.callback, "int (union J495U)",
                        function () return 1 end)
  H.eq(ok, false, "packed bitfield union callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed bitfield union clear callback error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after bitfield shape errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/495_j4_ffi_packed_bitfield_more_shapes ok")
