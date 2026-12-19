-- jit/307_j4_ffi_packed_three_args_function_pointer.lua -- three packed args.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/307_j4_ffi_packed_three_args_function_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/307_j4_ffi_packed_three_args_function_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J307P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J307P", {1, 2})
local q2 = ffi.new("struct J307P", {3, 4})
local q3 = ffi.new("struct J307P", {5, 6})
local f = ffi.callback(
  "int (* (struct J307P, struct J307P, struct J307P))(int)",
  function () return a end)

do H.eq(f(q1, q2, q3)(-3), 3, "three packed args return fnptr") end

do
  local s = 0
  for i = 1, 10 do s = s + f(q1, q2, q3)(-i) end
  H.eq(s, 55, "three packed args fnptr loop")
end

do
  f:set(function () return nil end)
  H.eq(f(q1, q2, q3), nil, "three packed args return NULL")
end

do
  f:set(function () error("e307") end)
  H.eq(f(q1, q2, q3), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e307", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "int (* (struct J307P, struct J307P, struct J307P))(int)",
    function () return a end)
  H.eq(g(q1, q2, q3)(-4), 4, "new three packed callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/307_j4_ffi_packed_three_args_function_pointer ok")
