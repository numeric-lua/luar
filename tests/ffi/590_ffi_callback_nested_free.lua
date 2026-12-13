-- ffi/590_ffi_callback_nested_free.lua -- free() inside a nested callback.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local inner
inner = ffi.callback("int (int)", function (x)
  inner:free()
  return x
end)
local outer = ffi.callback("int (int)", function (x)
  return inner(x) + 10
end)

do H.eq(outer(1), 10, "nested free rejected, outer continues") end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                   1, true) ~= nil, "error reported")
end

do
  inner:set(function (x) return x + 1 end)
  H.eq(inner(1), 2, "inner usable after rejection")
end

do
  inner:free()
  H.raises(function () return inner(1) end, "already freed")
end

do
  H.eq(outer(2), 0, "outer reports freed inner")
  outer:free()
end

print("ffi/590_ffi_callback_nested_free ok")
