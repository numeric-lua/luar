-- ffi/561_ffi_callback_nested_error.lua -- nested callbacks contain errors.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local inner = ffi.cast("int (*)(int)", function () error("inner561") end)
local outer = ffi.cast("int (*)(int)", function (x)
  local r = inner(x)
  return r + 5
end)

do
  H.eq(outer(1), 5, "outer continues after inner error")
end

do
  local err = ffi.callback_error()
  H.check(err:find("inner561", 1, true) ~= nil, "inner error reported")
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
end

do
  H.eq(outer(2), 5, "outer repeat")
end

do
  H.eq(inner(1), 0, "inner standalone zero")
end

print("ffi/561_ffi_callback_nested_error ok")
