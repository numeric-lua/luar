-- ffi/582_ffi_callback_set_error.lua -- failed cb:set preserves receiver.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x + 1 end)

do H.eq(f(1), 2, "initial receiver") end

do
  H.raises(function () f:set(5) end, "function expected")
end

do H.eq(f(1), 2, "receiver preserved") end

do
  f:set(function (x) return x * 2 end)
  H.eq(f(3), 6, "new receiver")
end

do
  H.eq(f(4), 8, "new receiver repeat")
end

print("ffi/582_ffi_callback_set_error ok")
