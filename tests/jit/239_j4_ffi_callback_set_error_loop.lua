-- jit/239_j4_ffi_callback_set_error_loop.lua -- set to an erroring receiver.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/239_j4_ffi_callback_set_error_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/239_j4_ffi_callback_set_error_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J239P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J239P", {1, 2})
local f
f = ffi.callback("int (struct J239P, int)", function (v, n)
  f:set(function () error("e239") end)
  return n
end)

do H.eq(f(p, 1), 1, "first receiver") end

do
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 0, "erroring loop")
end

do
  H.check(ffi.callback_error():find("e239", 1, true) ~= nil, "error report")
end

do
  f:set(function (v, n) return v.c + n end)
  local s = 0
  for i = 1, 10 do s = s + f(p, i) end
  H.eq(s, 65, "recovered loop")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
  local g = ffi.callback("int (struct J239P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/239_j4_ffi_callback_set_error_loop ok")
