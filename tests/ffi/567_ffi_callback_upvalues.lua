-- ffi/567_ffi_callback_upvalues.lua -- closures/upvalues in callbacks.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
]]

local stored

do
  local n = 0
  local f = ffi.callback("int (int)", function (x) n = n + 1; return n + x end)
  H.eq(f(1), 2, "first upvalue call")
  H.eq(f(1), 3, "second upvalue call")
end

do
  local base = 10
  local f = ffi.callback("int (int)", function (x) return base + x end)
  H.eq(f(5), 15, "captured base")
  base = 20
  H.eq(f(5), 25, "updated base")
end

do
  local a, b = 0, 0
  local f = ffi.callback("int (int)", function () a = a + 1; return a end)
  local g = ffi.callback("int (int)", function () b = b + 1; return b end)
  f(1); f(1); g(1)
  H.eq(a, 2, "first closure state")
  H.eq(b, 1, "second closure state")
end

do
  local k = 3
  local f = ffi.callback("int (int)", function (x) return x * k end)
  stored = f
  lib.helper_set_cb(f)
  H.eq(lib.helper_call_cb(4), 12, "C sees upvalue")
  k = 5
  H.eq(lib.helper_call_cb(4), 20, "C sees updated upvalue")
end

do
  collectgarbage("collect")
  H.eq(lib.helper_call_cb(2), 10, "upvalue after GC")
end

print("ffi/567_ffi_callback_upvalues ok")
