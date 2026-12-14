-- ffi/611_ffi_callback_c_in_coroutine.lua -- C invokes a stored callback
-- while the Lua caller is a coroutine.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]])

local f = ffi.callback("int (int)", function (x) return x + 1 end)
lib.helper_set_cb(f)

do
  local co = coroutine.create(function () return lib.helper_call_cb(3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 4, "C callback from coroutine")
end

do
  H.eq(lib.helper_call_cb(5), 6, "C callback from main")
end

do
  f:set(function (x) return x * 2 end)
  local co = coroutine.wrap(function () return lib.helper_call_cb(4) end)
  H.eq(co(), 8, "updated callback from coroutine")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x - 1 end)
  lib.helper_set_cb(g)
  H.eq(lib.helper_call_cb(4), 3, "new stored callback")
  g:free()
end

print("ffi/611_ffi_callback_c_in_coroutine ok")
