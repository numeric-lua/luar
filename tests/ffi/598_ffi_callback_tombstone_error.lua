-- ffi/598_ffi_callback_tombstone_error.lua -- tombstones do not touch the
-- pending callback error.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.callback_error()
local bad = ffi.callback("int (int)", function () error("sentinel598") end)
bad(1)

local f = ffi.callback("int (int)", function (x) return x end)
local cf = ffi.cast("int (*)(int)", f)
f:free()

do H.eq(cf(2), 0, "tombstone return") end

do
  local err = ffi.callback_error()
  H.check(err ~= nil and err:find("sentinel598", 1, true) ~= nil,
          "tombstone preserves pending error")
end

do H.eq(ffi.callback_error(), nil, "consumed") end

do
  H.raises(function () return f(1) end, "already freed")
  H.eq(ffi.callback_error(), nil, "Lua rejection is not a callback error")
end

print("ffi/598_ffi_callback_tombstone_error ok")
