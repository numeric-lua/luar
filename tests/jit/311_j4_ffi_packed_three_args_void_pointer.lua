-- jit/311_j4_ffi_packed_three_args_void_pointer.lua -- three packed -> void*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/311_j4_ffi_packed_three_args_void_pointer: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/311_j4_ffi_packed_three_args_void_pointer: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J311P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local arr = ffi.new("int[2]", {7, 8})
local q1 = ffi.new("struct J311P", {1, 2})
local q2 = ffi.new("struct J311P", {3, 4})
local q3 = ffi.new("struct J311P", {5, 6})
local f = ffi.callback(
  "void * (struct J311P, struct J311P, struct J311P)",
  function () return arr end)

do H.eq(ffi.cast("int *", f(q1, q2, q3))[0], 7, "three packed args void*") end

do
  local s = 0
  for _ = 1, 10 do s = s + ffi.cast("int *", f(q1, q2, q3))[0] end
  H.eq(s, 70, "three packed void* loop")
end

do
  f:set(function () return nil end)
  H.eq(f(q1, q2, q3), nil, "three packed args return NULL")
end

do
  f:set(function () error("e311") end)
  H.eq(f(q1, q2, q3), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e311", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "void * (struct J311P, struct J311P, struct J311P)",
    function () return arr + 1 end)
  H.eq(ffi.cast("int *", g(q1, q2, q3))[0], 8, "new three packed void* callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/311_j4_ffi_packed_three_args_void_pointer ok")
