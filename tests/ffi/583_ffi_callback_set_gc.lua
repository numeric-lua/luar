-- ffi/583_ffi_callback_set_gc.lua -- replacing the receiver releases the old one.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x + 1 end)

do H.eq(f(1), 2, "initial") end

do
  f:set(function (x) return x + 10 end)
  H.eq(f(1), 11, "replacement")
end

do
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(f(1), 11, "after GC")
end

do
  local g = function (x) return x * 2 end
  f:set(g)
  H.eq(f(3), 6, "set local function")
end

do
  H.eq(f(4), 8, "repeat")
end

print("ffi/583_ffi_callback_set_gc ok")
