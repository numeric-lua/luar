-- jit/479_j4_ffi_packed_union_edges.lua -- packed union callback/call edges.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/479_j4_ffi_packed_union_edges: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/479_j4_ffi_packed_union_edges: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
union J479U { int i; char c; } __attribute__((packed));
union J479F { double d; char c; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback,
                        "int (union J479U, union J479U, union J479U)",
                        function () return 1 end)
  H.eq(ok, false, "packed union callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed union clear callback error")
end

do
  local ok, err = pcall(ffi.cast,
                        "int (*)(union J479U, union J479U, union J479U)",
                        function () return 1 end)
  H.eq(ok, false, "packed union cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "packed union clear cast error")
end

do
  local fn = ffi.cast("int (*)(union J479U, union J479U, union J479U)",
                      ffi.C.abs)
  local u = ffi.new("union J479U", { i = 1 })
  local ok, err = pcall(function () return fn(u, u, u) end)
  H.eq(ok, false, "packed union call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "packed union clear call error")
end

do
  local f = ffi.callback("int (union J479F)", function (u)
    return u.d == 2.5 and 7 or 0
  end)
  local u = ffi.new("union J479F")
  u.d = 2.5
  H.eq(f(u), 7, "packed floating union callback works")
  f:free()
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after packed union errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/479_j4_ffi_packed_union_edges ok")
