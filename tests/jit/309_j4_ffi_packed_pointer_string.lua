-- jit/309_j4_ffi_packed_pointer_string.lua -- packed callback returns char*.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/309_j4_ffi_packed_pointer_string: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/309_j4_ffi_packed_pointer_string: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J309P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q1 = ffi.new("struct J309P", {1, 2})
local q2 = ffi.new("struct J309P", {3, 4})
local f = ffi.callback("const char * (struct J309P, struct J309P)",
                       function () return ffi.cast("const char *", s) end)

do H.eq(ffi.string(f(q1, q2)), "abc", "packed callback returns string pointer") end

do
  local n = 0
  for _ = 1, 10 do n = n + #ffi.string(f(q1, q2)) end
  H.eq(n, 30, "packed string pointer loop")
end

do
  f:set(function () return nil end)
  H.eq(f(q1, q2), nil, "packed callback returns NULL")
end

do
  f:set(function () error("e309") end)
  H.eq(f(q1, q2), nil, "error returns NULL")
  H.check(ffi.callback_error():find("e309", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

do
  local g = ffi.callback("const char * (struct J309P, struct J309P)",
                         function () return ffi.cast("const char *", s) end)
  H.eq(ffi.string(g(q1, q2)), "abc", "new packed string pointer callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/309_j4_ffi_packed_pointer_string ok")
