-- jit/476_j4_ffi_packed_call_shape_reject.lua -- unsupported call shapes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/476_j4_ffi_packed_call_shape_reject: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/476_j4_ffi_packed_call_shape_reject: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J476P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local p = ffi.new("struct J476P", {1, 2})

local function rejects (sig, ...)
  local fn = ffi.cast(sig, ffi.C.abs)
  local args = table.pack(...)
  local ok, err = pcall(function ()
    return fn(table.unpack(args, 1, args.n))
  end)
  H.eq(ok, false, sig .. " rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          sig .. " clear packed call error")
end

do
  rejects("int (*)(struct J476P, struct J476P, struct J476P, struct J476P)",
          p, p, p, p)
end
do rejects("int (*)(int, int, struct J476P)", 1, 2, p) end
do rejects("int (*)(int, int, struct J476P, struct J476P)", 1, 2, p, p) end
do
  rejects("int (*)(int, struct J476P, struct J476P, struct J476P, struct J476P)",
          1, p, p, p, p)
end
do rejects("struct J476P (*)(int, int, int, int, int, int)", 1, 2, 3, 4, 5, 6) end

do
  H.eq(a(-2), 2, "valid call after rejections")
  H.eq(ffi.callback_error(), nil, "no callback error")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/476_j4_ffi_packed_call_shape_reject ok")
