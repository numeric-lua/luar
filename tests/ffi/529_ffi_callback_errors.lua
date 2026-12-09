-- ffi/529_ffi_callback_errors.lua -- callback failures are contained.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local f = ffi.cast("int (*)(int)", function () error("boom529") end)
  H.eq(f(1), 0, "error callback returns zero")
end

do
  local f = ffi.cast("int (*)(int)", function () return {} end)
  H.eq(f(1), 0, "table return converts to zero")
end

do
  local f = ffi.cast("int (*)(int)", function () return "x" end)
  H.eq(f(1), 0, "string return converts to zero")
end

do
  local f = ffi.cast("int (*)(int)", function (x) return x + 1 end)
  H.eq(f(41), 42, "valid callback after errors")
end

do
  local f = ffi.cast("int (*)(int)", function (x) return x end)
  H.eq(f(-7), -7, "negative argument")
end

print("ffi/529_ffi_callback_errors ok")
