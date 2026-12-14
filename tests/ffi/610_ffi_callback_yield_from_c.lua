-- ffi/610_ffi_callback_yield_from_c.lua -- yield inside a C-invoked callback.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]])

ffi.callback_error()
local f = ffi.callback("int (int)", function ()
  coroutine.yield(1)
  return 1
end)
lib.helper_set_cb(f)

do
  local co = coroutine.create(function () return lib.helper_call_cb(1) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 0, "yield error becomes zero")
end

do
  H.check(ffi.callback_error():find("yield across a C-call boundary", 1, true) ~= nil,
          "yield error reported")
end

do
  f:set(function (x) return x + 1 end)
  H.eq(lib.helper_call_cb(1), 2, "C call after recovery")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
end

print("ffi/610_ffi_callback_yield_from_c ok")
