-- ffi/560_ffi_callback_error_latest.lua -- latest callback error is retained.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()

local a = ffi.cast("int (*)(int)", function () error("A560") end)
local b = ffi.cast("int (*)(int)", function () error("B560") end)
local ok = ffi.cast("int (*)(int)", function (x) return x end)

do
  a(1)
  local err = ffi.callback_error()
  H.check(err:find("A560", 1, true) ~= nil, "first error")
end

do
  a(1)
  b(1)
  local err = ffi.callback_error()
  H.check(err:find("B560", 1, true) ~= nil, "latest error")
end

do
  H.eq(ffi.callback_error(), nil, "consumed")
end

do
  a(1)
  ok(1)
  local err = ffi.callback_error()
  H.check(err:find("A560", 1, true) ~= nil, "error survives success")
end

do
  H.eq(ffi.callback_error(), nil, "consumed after success")
end

print("ffi/560_ffi_callback_error_latest ok")
