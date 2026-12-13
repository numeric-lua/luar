-- ffi/599_ffi_callback_tombstone_repeat.lua -- repeated retired calls.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local f = ffi.callback("int (int)", function (x) return x end)
local cf = ffi.cast("int (*)(int)", f)
ffi.callback_error()
f:free()

do H.eq(cf(1), 0, "first tombstone") end

do
  local s = 0
  for i = 1, 1000 do s = s + cf(i) end
  H.eq(s, 0, "repeated tombstones")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  H.raises(function () return f(1) end, "already freed")
end

do
  collectgarbage("collect")
  H.eq(cf(2), 0, "tombstone after GC with reference held")
end

print("ffi/599_ffi_callback_tombstone_repeat ok")
