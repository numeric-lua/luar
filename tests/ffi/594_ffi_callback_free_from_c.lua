-- ffi/594_ffi_callback_free_from_c.lua -- free() inside a C-invoked callback.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]])

ffi.callback_error()
local f
f = ffi.callback("int (int)", function (x)
  f:free()
  return x
end)
lib.helper_set_cb(f)

do H.eq(lib.helper_call_cb(3), 0, "C call fails cleanly") end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                   1, true) ~= nil, "error message")
end

do
  f:set(function (x) return x + 1 end)
  H.eq(lib.helper_call_cb(3), 4, "C call after set")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  H.eq(lib.helper_call_cb(5), 0, "C tombstone returns zero")
end

print("ffi/594_ffi_callback_free_from_c ok")
