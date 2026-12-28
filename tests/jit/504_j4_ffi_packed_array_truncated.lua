-- jit/504_j4_ffi_packed_array_truncated.lua -- truncated packed array struct.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/504_j4_ffi_packed_array_truncated: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/504_j4_ffi_packed_array_truncated: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J504A { int a[2]; char b; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J504A")
p.a[0] = 1
p.a[1] = 2
p.b = 3

do H.eq(ffi.sizeof("struct J504A"), 9, "truncated packed array size") end

do
  local ok, err = pcall(ffi.callback, "int (struct J504A)",
                        function () return 1 end)
  H.eq(ok, false, "truncated packed array callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "truncated packed array callback error")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J504A)",
                        function () return 1 end)
  H.eq(ok, false, "truncated packed array cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "truncated packed array cast error")
end

do
  local fn = ffi.cast("int (*)(struct J504A)", ffi.C.abs)
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "truncated packed array call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "truncated packed array call error")
end

do
  H.eq(p.a[0] + p.a[1] + p.b, 6, "truncated packed array fields intact")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after truncated array errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/504_j4_ffi_packed_array_truncated ok")
