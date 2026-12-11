-- ffi/562_ffi_callback_error_gc.lua -- pending callback error survives GC.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local f = ffi.cast("int (*)(int)", function () error("gc562") end)

do
  f(1)
  local err = ffi.callback_error()
  H.check(err:find("gc562", 1, true) ~= nil, "initial error")
  f(1)
end

collectgarbage("collect")
collectgarbage("collect")

do
  local err = ffi.callback_error()
  H.check(type(err) == "string", "error after GC")
  H.check(err:find("gc562", 1, true) ~= nil, "message after GC")
end

do
  H.eq(ffi.callback_error(), nil, "consumed after GC")
end

do
  f(1)
  local err = ffi.callback_error()
  H.check(err:find("gc562", 1, true) ~= nil, "new error after GC")
end

print("ffi/562_ffi_callback_error_gc ok")
