-- jit/302_j4_ffi_packed_function_pointer_roundtrip.lua -- packed round-trip.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/302_j4_ffi_packed_function_pointer_roundtrip: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/302_j4_ffi_packed_function_pointer_roundtrip: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J302P { char c; int i; } __attribute__((packed));
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J302P", {1, 2})
local f = ffi.callback("int (* (struct J302P))(int)",
                       function () return lib.helper_id_fn(a) end)

do H.eq(f(q)(-3), 3, "packed round-trip returns abs") end

do
  f:set(function () return lib.helper_id_fn(p) end)
  H.eq(f(q), nil, "packed round-trip returns NULL")
end

do
  f:set(function () return lib.helper_id_fn(a) end)
  H.eq(f(q)(-4), 4, "packed round-trip restored")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/302_j4_ffi_packed_function_pointer_roundtrip ok")
