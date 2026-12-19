-- jit/303_j4_ffi_packed_function_pointer_coroutine.lua -- packed fnptr in co.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/303_j4_ffi_packed_function_pointer_coroutine: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/303_j4_ffi_packed_function_pointer_coroutine: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J303P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J303P", {1, 2})
local f = ffi.callback("int (* (struct J303P))(int)", function () return a end)

do
  local co = coroutine.create(function () return f(q)(-3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 3, "packed fn pointer in coroutine")
end

do
  f:set(function () return nil end)
  local co = coroutine.wrap(function () return f(q) end)
  H.eq(co(), nil, "packed NULL in coroutine")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J303P))(int)", function () return a end)
  H.eq(g(q)(-4), 4, "new packed callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/303_j4_ffi_packed_function_pointer_coroutine ok")
