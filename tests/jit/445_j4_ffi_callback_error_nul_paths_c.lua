-- jit/445_j4_ffi_callback_error_nul_paths_c.lua -- NUL errors across paths.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/445_j4_ffi_callback_error_nul_paths_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/445_j4_ffi_callback_error_nul_paths_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct Pair { int a; int b; };
int helper_cb_j442 (int (*)(int, int, int));
struct Pair call_pair_ret_cb (struct Pair (*)(void));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local msg1 = "inner\0one"
local msg2 = "outer\0two"
local inner = ffi.callback("int (int, int, int)", function ()
  error(msg1, 0)
end)
local outer = ffi.callback("int (int, int, int)", function ()
  lib.helper_cb_j442(inner)
  return 7
end)

do
  H.eq(outer(1, 2, 3), 7, "outer succeeds after inner error")
  local e = ffi.callback_error()
  H.eq(#e, 9, "nested inner error length")
  H.eq(e, msg1, "nested inner NUL kept")
end

do
  outer:set(function ()
    lib.helper_cb_j442(inner)
    error(msg2, 0)
  end)
  H.eq(outer(1, 2, 3), 0, "outer error result")
  local e = ffi.callback_error()
  H.eq(#e, 9, "outer overrides inner length")
  H.eq(e, msg2, "outer NUL kept")
end

do
  local co = coroutine.create(function () return lib.helper_cb_j442(inner) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(r, 0, "coroutine error result")
  local e = ffi.callback_error()
  H.eq(#e, 9, "coroutine NUL length")
  H.eq(e, msg1, "coroutine NUL kept")
end

do
  local long = string.rep("A\0B", 100)
  inner:set(function () error(long, 0) end)
  lib.helper_cb_j442(inner)
  local e = ffi.callback_error()
  H.eq(#e, 300, "long NUL length")
  H.eq(e, long, "long NUL kept")
end

do
  local pair = ffi.callback("struct Pair (void)", function ()
    error(msg1, 0)
  end)
  local p = lib.call_pair_ret_cb(pair)
  H.eq(p.a, 0, "aggregate zero a")
  H.eq(p.b, 0, "aggregate zero b")
  local e = ffi.callback_error()
  H.eq(#e, 9, "aggregate NUL length")
  H.eq(e, msg1, "aggregate NUL kept")
  pair:free()
end

inner:free()
outer:free()
do
  H.raises(function () return inner(1, 2, 3) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/445_j4_ffi_callback_error_nul_paths_c ok")
