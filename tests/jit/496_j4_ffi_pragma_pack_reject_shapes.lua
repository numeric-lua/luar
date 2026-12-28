-- jit/496_j4_ffi_pragma_pack_reject_shapes.lua -- pragma pack rejection shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/496_j4_ffi_pragma_pack_reject_shapes: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/496_j4_ffi_pragma_pack_reject_shapes: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
#pragma pack(push, 1)
typedef struct { long long a; char b; } J496P;
typedef struct { unsigned a : 3; unsigned b : 5; } J496B;
#pragma pack(pop)
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("J496P", { 40, 2 })

do H.eq(ffi.sizeof("J496P"), 9, "pragma truncated packed size") end
do H.eq(ffi.sizeof("J496B"), 1, "pragma packed bitfield size") end

do
  local ok, err = pcall(ffi.callback, "int (J496P)",
                        function () return 1 end)
  H.eq(ok, false, "pragma truncated callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma truncated clear callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(J496P)",
                        function () return 1 end)
  H.eq(ok, false, "pragma truncated cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma truncated clear cast error")
end

do
  local fn = ffi.cast("int (*)(J496P)", ffi.C.abs)
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "pragma truncated call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "pragma truncated clear call error")
end

do
  local ok, err = pcall(ffi.callback, "int (J496B)",
                        function () return 1 end)
  H.eq(ok, false, "pragma bitfield callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma bitfield clear callback error")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after pragma errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/496_j4_ffi_pragma_pack_reject_shapes ok")
