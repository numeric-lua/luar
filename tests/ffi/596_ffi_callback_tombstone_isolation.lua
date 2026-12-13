-- ffi/596_ffi_callback_tombstone_isolation.lua -- retiring one callback does
-- not affect another.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local a = ffi.callback("int (int)", function (x) return x + 1 end)
local b = ffi.callback("int (int)", function (x) return x * 2 end)
local ca = ffi.cast("int (*)(int)", a)
local cb = ffi.cast("int (*)(int)", b)

do
  a:free()
  H.eq(ca(1), 0, "retired tombstone")
  H.eq(cb(3), 6, "other callback works")
end

do
  H.eq(b(4), 8, "other direct callback works")
end

do
  b:free()
  H.eq(cb(3), 0, "second tombstone")
end

do
  collectgarbage("collect")
  H.eq(ca(1), 0, "first tombstone after GC")
end

do
  H.raises(function () return a(1) end, "already freed")
end

print("ffi/596_ffi_callback_tombstone_isolation ok")
