-- jit/317_j4_ffi_packed_mixed_string.lua -- mixed scalar/packed -> char*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/317_j4_ffi_packed_mixed_string: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/317_j4_ffi_packed_mixed_string: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J317P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q = ffi.new("struct J317P", {1, 2})
local f = ffi.callback("const char * (int, struct J317P)",
                       function () return ffi.cast("const char *", s) end)

do H.eq(ffi.string(f(1, q)), "abc", "mixed args return string") end

do
  local n = 0
  for i = 1, 10 do n = n + #ffi.string(f(i, q)) end
  H.eq(n, 30, "mixed string loop")
end

do
  f:set(function () return nil end)
  H.eq(f(1, q), nil, "mixed args return NULL")
end

do
  f:set(function () error("e317") end)
  H.eq(f(1, q), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e317", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("const char * (int, struct J317P)",
                         function () return ffi.cast("const char *", s) end)
  H.eq(ffi.string(g(1, q)), "abc", "new mixed packed string callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/317_j4_ffi_packed_mixed_string ok")
