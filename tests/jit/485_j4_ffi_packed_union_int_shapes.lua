-- jit/485_j4_ffi_packed_union_int_shapes.lua -- packed integer union shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/485_j4_ffi_packed_union_int_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/485_j4_ffi_packed_union_int_shapes: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
union J485U { int i; char c; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback, "union J485U (void)", function () end)
  H.eq(ok, false, "packed union return callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed union return clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "union J485U (*)(void)", function () end)
  H.eq(ok, false, "packed union return cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed union return clear cast error")
end

do
  local fn = ffi.cast("union J485U (*)(int, int)", ffi.C.abs)
  local ok, err = pcall(function () return fn(1, 2) end)
  H.eq(ok, false, "packed union return call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "packed union return clear call error")
end

do
  local ok, err = pcall(ffi.callback, "int (union J485U)", function () return 1 end)
  H.eq(ok, false, "packed union arg callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed union arg clear callback error")
end

do
  local fn = ffi.cast("int (*)(union J485U)", ffi.C.abs)
  local u = ffi.new("union J485U", { i = 1 })
  local ok, err = pcall(function () return fn(u) end)
  H.eq(ok, false, "packed union arg call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "packed union arg clear call error")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after union shape errors")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/485_j4_ffi_packed_union_int_shapes ok")
