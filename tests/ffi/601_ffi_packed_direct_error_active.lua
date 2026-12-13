-- ffi/601_ffi_packed_direct_error_active.lua -- direct packed errors leave
-- the callback inactive.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F601P { char c; int i; } __attribute__((packed));
]]

ffi.callback_error()
local p = ffi.new("struct F601P", {1, 2})
local f = ffi.callback("int (struct F601P)", function () error("act601") end)

do H.eq(f(p), 0, "error result") end

do
  H.check(ffi.callback_error():find("act601", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local g = ffi.callback("int (struct F601P)", function (v) return v.c + v.i end)
  H.eq(g(p), 3, "new callback after error")
  g:free()
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
end

print("ffi/601_ffi_packed_direct_error_active ok")
