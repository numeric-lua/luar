-- ffi/578_ffi_packed_direct_recover.lua -- recovery after a direct callback
-- error.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F578P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F578P", {1, 2})
local f = ffi.callback("int (struct F578P)", function () error("rec578") end)

do
  H.eq(f(p), 0, "error result")
end

do
  H.check(ffi.callback_error():find("rec578", 1, true) ~= nil, "error report")
end

do
  f:set(function (v) return v.c + v.i end)
  H.eq(f(p), 3, "after set")
end

do
  H.eq(f(ffi.new("struct F578P", {4, 5})), 9, "second direct call")
end

do
  H.eq(f(p), 3, "repeat direct call")
end

print("ffi/578_ffi_packed_direct_recover ok")
