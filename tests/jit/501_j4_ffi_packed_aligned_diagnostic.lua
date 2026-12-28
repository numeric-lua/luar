-- jit/501_j4_ffi_packed_aligned_diagnostic.lua -- packed+aligned diagnostics.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/501_j4_ffi_packed_aligned_diagnostic: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/501_j4_ffi_packed_aligned_diagnostic: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J501A { char c; int i; } __attribute__((packed, aligned(2)));
struct J501S { char c; int i; } __attribute__((packed, aligned(8)));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  H.eq(ffi.sizeof("struct J501A"), 6, "packed aligned size")
  H.eq(ffi.alignof("struct J501A"), 2, "packed aligned align")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J501A)",
                        function () return 1 end)
  H.eq(ok, false, "packed aligned callback rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned callback diagnostic")
end

do
  local ok, err = pcall(ffi.cast, "int (*)(struct J501A)",
                        function () return 1 end)
  H.eq(ok, false, "packed aligned cast rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned cast diagnostic")
end

do
  local fn = ffi.cast("int (*)(struct J501A)", ffi.C.abs)
  local p = ffi.new("struct J501A", { 1, 2 })
  local ok, err = pcall(function () return fn(p) end)
  H.eq(ok, false, "packed aligned call rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned call diagnostic")
end

do
  local ok, err = pcall(ffi.callback, "int (struct J501S)",
                        function () return 1 end)
  H.eq(ok, false, "packed aligned size mismatch rejected")
  H.check(tostring(err):find("packed or aligned overrides must be passed by pointer",
                             1, true) ~= nil,
          "packed aligned size diagnostic")
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after aligned diagnostics")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/501_j4_ffi_packed_aligned_diagnostic ok")
