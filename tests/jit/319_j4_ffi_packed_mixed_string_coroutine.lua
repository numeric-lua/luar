-- jit/319_j4_ffi_packed_mixed_string_coroutine.lua -- mixed string in co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/319_j4_ffi_packed_mixed_string_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/319_j4_ffi_packed_mixed_string_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J319P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q = ffi.new("struct J319P", {1, 2})
local f = ffi.callback("const char * (int, struct J319P)",
                       function () return ffi.cast("const char *", s) end)

do
  local co = coroutine.create(function () return ffi.string(f(1, q)) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, "abc", "mixed string in coroutine")
end

do
  f:set(function () error("e319") end)
  local co = coroutine.wrap(function () return f(1, q) end)
  H.eq(co(), nil, "erroring mixed string callback returns NULL in coroutine")
end

do H.check(ffi.callback_error():find("e319", 1, true) ~= nil, "error report") end

do
  f:set(function () return ffi.cast("const char *", s) end)
  local co = coroutine.wrap(function () return ffi.string(f(1, q)) end)
  H.eq(co(), "abc", "recovered mixed string in coroutine")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/319_j4_ffi_packed_mixed_string_coroutine ok")
