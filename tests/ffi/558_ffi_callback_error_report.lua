-- ffi/558_ffi_callback_error_report.lua -- ffi.callback_error reporting.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()

do
  local f = ffi.cast("int (*)(int)", function (x) return x end)
  H.eq(f(1), 1, "valid callback")
  H.eq(ffi.callback_error(), nil, "no error after valid")
end

do
  local f = ffi.cast("int (*)(int)", function () error("boom558") end)
  H.eq(f(1), 0, "error callback result")
  local err = ffi.callback_error()
  H.check(type(err) == "string", "error string")
  H.check(err:find("boom558", 1, true) ~= nil, "error message")
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
end

do
  local f = ffi.cast("int (*)(int)", function () error("again558") end)
  f(1)
  local err = ffi.callback_error()
  H.check(err:find("again558", 1, true) ~= nil, "second error")
end

do
  H.eq(ffi.callback_error(), nil, "second consumed")
end

print("ffi/558_ffi_callback_error_report ok")
