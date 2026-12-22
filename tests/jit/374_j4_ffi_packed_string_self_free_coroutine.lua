-- jit/374_j4_ffi_packed_string_self_free_coroutine.lua -- string self-free co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/374_j4_ffi_packed_string_self_free_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/374_j4_ffi_packed_string_self_free_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J374P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local q = ffi.new("struct J374P", {1, 2})
local hits = 0
local tried = false
local f
f = ffi.callback("const char * (int, struct J374P)", function ()
  hits = hits + 1
  if not tried then
    tried = true
    f:free()
  end
  return ffi.cast("const char *", s)
end)

do
  local co = coroutine.create(function () return f(1, q) end)
  local ok, ret = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(ret, nil, "rejected self-free yields NULL")
  H.eq(hits, 1, "receiver ran")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active in coroutine")
end

do
  local co = coroutine.wrap(function () return ffi.string(f(1, q)) end)
  H.eq(co(), "abc", "callback remains usable after rejection")
  H.eq(hits, 2, "second call ran")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("const char * (int, struct J374P)",
                         function () return ffi.cast("const char *", s) end)
  local co = coroutine.wrap(function () return ffi.string(g(1, q)) end)
  H.eq(co(), "abc", "new packed string callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/374_j4_ffi_packed_string_self_free_coroutine ok")
