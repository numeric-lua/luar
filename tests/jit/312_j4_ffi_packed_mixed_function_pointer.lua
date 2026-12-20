-- jit/312_j4_ffi_packed_mixed_function_pointer.lua -- mixed args -> fnptr.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/312_j4_ffi_packed_mixed_function_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/312_j4_ffi_packed_mixed_function_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J312P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J312P", {1, 2})
local f = ffi.callback("int (* (int, struct J312P))(int)",
                       function () return a end)

do H.eq(f(1, q)(-3), 3, "mixed args return fnptr") end

do
  local s = 0
  for i = 1, 10 do s = s + f(i, q)(-i) end
  H.eq(s, 55, "mixed args fnptr loop")
end

do
  f:set(function () return nil end)
  H.eq(f(1, q), nil, "mixed args return NULL")
end

do
  f:set(function () error("e312") end)
  H.eq(f(1, q), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e312", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("int (* (int, struct J312P))(int)",
                         function () return a end)
  H.eq(g(1, q)(-4), 4, "new mixed packed callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/312_j4_ffi_packed_mixed_function_pointer ok")
