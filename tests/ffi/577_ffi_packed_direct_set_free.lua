-- ffi/577_ffi_packed_direct_set_free.lua -- set/free on direct packed callbacks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F577P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F577P", {1, 2})
local f = ffi.callback("int (struct F577P)", function () return 1 end)

do H.eq(f(p), 1, "initial callback") end

do
  f:set(function () return 2 end)
  H.eq(f(p), 2, "set callback")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  H.raises(function () f:set(function () return 3 end) end, "already freed")
end

do
  H.raises(function () f:free() end, "already freed")
end

print("ffi/577_ffi_packed_direct_set_free ok")
