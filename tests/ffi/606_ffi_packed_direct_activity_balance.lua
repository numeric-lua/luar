-- ffi/606_ffi_packed_direct_activity_balance.lua -- repeated direct calls
-- leave the callback inactive.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F606P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F606P", {1, 2})
local f = ffi.callback("int (struct F606P, int)",
                       function (v, n) return v.c + n end)

do
  local s = 0
  for i = 1, 1000 do s = s + f(p, i) end
  H.eq(s, 501500, "repeated direct calls")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct F606P)", function (v) return v.i end)
  H.eq(g(p), 2, "new callback")
  g:free()
end

do
  collectgarbage("collect")
  H.eq(type(f), "cdata", "freed cdata retained")
end

do
  H.raises(function () f:set(function () return 0 end) end, "already freed")
end

print("ffi/606_ffi_packed_direct_activity_balance ok")
