-- jit/354_j4_ffi_packed_void_errno.lua -- packed void callback + errno.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/354_j4_ffi_packed_void_errno: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/354_j4_ffi_packed_void_errno: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J354P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()
ffi.errno(0)

local q = ffi.new("struct J354P", {1, 2})
local f = ffi.callback("void (int, struct J354P)", function ()
  ffi.errno(333)
end)

do
  H.eq(select("#", f(1, q)), 0, "packed void returns nothing")
  H.eq(ffi.errno(), 333, "errno visible")
end

do
  f:set(function ()
    ffi.errno(444)
    error("e354")
  end)
  H.eq(select("#", f(1, q)), 0, "erroring void returns nothing")
  H.eq(ffi.errno(), 444, "errno retained on error")
  H.check(ffi.callback_error():find("e354", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("void (int, struct J354P)", function () end)
  H.eq(select("#", g(1, q)), 0, "new packed void callback")
  g:free()
  ffi.errno(0)
end

do H.eq(ffi.callback_error(), nil, "error consumed") end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/354_j4_ffi_packed_void_errno ok")
