-- ffi/566_ffi_callback_stored.lua -- C stores a Lua callback.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]]

local cb = ffi.callback("int (int)", function (x) return x * 2 end)
lib.helper_set_cb(cb)

do H.eq(lib.helper_call_cb(3), 6, "stored callback") end

do
  collectgarbage("collect")
  H.eq(lib.helper_call_cb(4), 8, "callback survives GC")
end

do
  local cb2 = ffi.callback("int (int)", function (x) return x + 10 end)
  lib.helper_set_cb(cb2)
  H.eq(lib.helper_call_cb(5), 15, "replaced callback")
  cb = cb2
end

do
  H.eq(lib.helper_call_cb(6), 16, "replacement retained")
end

do
  H.eq(cb(7), 17, "local reference still callable")
end

print("ffi/566_ffi_callback_stored ok")
