-- jit/318_j4_ffi_packed_string_coroutine.lua -- packed string in coroutine.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/318_j4_ffi_packed_string_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/318_j4_ffi_packed_string_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J318P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q1 = ffi.new("struct J318P", {1, 2})
local q2 = ffi.new("struct J318P", {3, 4})
local f = ffi.callback("const char * (struct J318P, struct J318P)",
                       function () return ffi.cast("const char *", s) end)

do
  local co = coroutine.create(function () return ffi.string(f(q1, q2)) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, "abc", "packed string in coroutine")
end

do
  f:set(function () error("e318") end)
  local co = coroutine.wrap(function () return f(q1, q2) end)
  H.eq(co(), nil, "erroring packed string callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e318", 1, true) ~= nil, "error report") end

do
  f:set(function () return ffi.cast("const char *", s) end)
  local co = coroutine.wrap(function () return ffi.string(f(q1, q2)) end)
  H.eq(co(), "abc", "recovered packed string in coroutine")
end

do
  f:free()
  H.raises(function () return f(q1, q2) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/318_j4_ffi_packed_string_coroutine ok")
