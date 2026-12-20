-- jit/316_j4_ffi_packed_three_args_string.lua -- three packed args -> char*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/316_j4_ffi_packed_three_args_string: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/316_j4_ffi_packed_three_args_string: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J316P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q1 = ffi.new("struct J316P", {1, 2})
local q2 = ffi.new("struct J316P", {3, 4})
local q3 = ffi.new("struct J316P", {5, 6})
local f = ffi.callback(
  "const char * (struct J316P, struct J316P, struct J316P)",
  function () return ffi.cast("const char *", s) end)

do H.eq(ffi.string(f(q1, q2, q3)), "abc", "three packed args string") end

do
  local n = 0
  for _ = 1, 10 do n = n + #ffi.string(f(q1, q2, q3)) end
  H.eq(n, 30, "three packed string loop")
end

do
  f:set(function () return nil end)
  H.eq(f(q1, q2, q3), nil, "three packed args return NULL")
end

do
  f:set(function () error("e316") end)
  H.eq(f(q1, q2, q3), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e316", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback(
    "const char * (struct J316P, struct J316P, struct J316P)",
    function () return ffi.cast("const char *", s) end)
  H.eq(ffi.string(g(q1, q2, q3)), "abc", "new three packed string callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/316_j4_ffi_packed_three_args_string ok")
