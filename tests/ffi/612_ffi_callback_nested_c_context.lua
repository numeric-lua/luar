-- ffi/612_ffi_callback_nested_c_context.lua -- nested C calls keep the
-- calling coroutine context.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]])

ffi.callback_error()
local g = ffi.callback("int (int)", function (x)
  coroutine.yield(1)
  return x
end)
local f = ffi.callback("int (int)", function (x)
  lib.helper_set_cb(g)
  return lib.helper_call_cb(x) + 1
end)
lib.helper_set_cb(f)

local co = coroutine.create(function () return lib.helper_call_cb(5) end)

do
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 1, "inner yield yields zero, outer adds one")
end

do
  H.check(ffi.callback_error():find("yield across a C-call boundary", 1, true) ~= nil,
          "inner coroutine context preserved")
end

do
  lib.helper_set_cb(f)
  H.eq(lib.helper_call_cb(3), 1, "main nested call")
end

do
  H.check(ffi.callback_error():find("yield from outside a coroutine", 1, true) ~= nil,
          "main thread has no coroutine context")
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
  f:free()
  g:free()
  H.eq(type(f), "cdata", "freed callbacks retained")
end

print("ffi/612_ffi_callback_nested_c_context ok")
