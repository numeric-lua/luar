-- ffi/564_ffi_callback_constructor.lua -- ffi.callback construction.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()

do
  local f = ffi.callback("int (int)", function (x) return x * 2 end)
  H.eq(type(f), "cdata", "callback cdata")
  H.eq(f(3), 6, "callback call")
end

do
  local add = ffi.callback("int (int, int)", function (a, b) return a + b end)
  H.eq(add(2, 5), 7, "two arguments")
end

do
  local a = ffi.callback("int (int)", function (x) return x + 1 end)
  local b = ffi.callback("int (int)", function (x) return x + 2 end)
  H.eq(a(1), 2, "first callback")
  H.eq(b(1), 3, "second callback")
end

do
  local f = ffi.callback("int (int)", function () error("cb564") end)
  H.eq(f(1), 0, "error result")
  local err = ffi.callback_error()
  H.check(err:find("cb564", 1, true) ~= nil, "error reported")
end

do
  H.raises(function () ffi.callback("int (int)", 5) end, "function expected")
end

print("ffi/564_ffi_callback_constructor ok")
