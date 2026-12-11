-- ffi/563_ffi_callback_error_values.lua -- non-string error values.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()

do
  local f = ffi.cast("int (*)(int)", function () error({code = 7}) end)
  H.eq(f(1), 0, "table error result")
  H.eq(ffi.callback_error(), "callback error", "table error generic")
end

do
  local f = ffi.cast("int (*)(int)", function () error("plain563") end)
  f(1)
  local err = ffi.callback_error()
  H.check(err:find("plain563", 1, true) ~= nil, "string error kept")
end

do
  local f = ffi.cast("int (*)(int)", function () error(nil) end)
  f(1)
  H.eq(type(ffi.callback_error()), "string", "nil error becomes string")
end

do
  local f = ffi.cast("int (*)(int)", function () error("level563", 0) end)
  f(1)
  local err = ffi.callback_error()
  H.check(err:find("level563", 1, true) ~= nil, "level zero preserved")
end

do
  H.eq(ffi.callback_error(), nil, "consumed")
end

print("ffi/563_ffi_callback_error_values ok")
