-- jit/477_j4_ffi_cast_packed_callback_reject.lua -- cast callback shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/477_j4_ffi_cast_packed_callback_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/477_j4_ffi_cast_packed_callback_reject: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J477P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function rejects (sig)
  local ok, err = pcall(ffi.cast, sig, function () return 1 end)
  H.eq(ok, false, sig .. " cast rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          sig .. " clear cast callback error")
end

do rejects("int (*)(struct J477P, struct J477P, struct J477P, struct J477P)") end
do rejects("int (*)(int, int, struct J477P)") end
do rejects("int (*)(int, int, struct J477P, struct J477P)") end
do rejects("int (*)(int, struct J477P, struct J477P, struct J477P, struct J477P)") end
do rejects("struct J477P (*)(int, int)") end

do
  local a = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(a(-3), 3, "valid function pointer cast after rejections")
  H.eq(ffi.callback_error(), nil, "no callback error")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/477_j4_ffi_cast_packed_callback_reject ok")
