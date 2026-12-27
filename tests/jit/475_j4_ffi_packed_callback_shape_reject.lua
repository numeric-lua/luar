-- jit/475_j4_ffi_packed_callback_shape_reject.lua -- unsupported callback shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/475_j4_ffi_packed_callback_shape_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/475_j4_ffi_packed_callback_shape_reject: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J475P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function rejects (sig)
  local ok, err = pcall(ffi.callback, sig, function () return 1 end)
  H.eq(ok, false, sig .. " rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          sig .. " clear packed callback error")
end

do rejects("int (struct J475P, struct J475P, struct J475P, struct J475P)") end
do rejects("int (int, int, struct J475P)") end
do rejects("int (int, int, struct J475P, struct J475P)") end
do rejects("int (int, struct J475P, struct J475P, struct J475P, struct J475P)") end
do rejects("struct J475P (int, int)") end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after rejections")
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/475_j4_ffi_packed_callback_shape_reject ok")
