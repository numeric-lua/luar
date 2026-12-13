-- ffi/600_ffi_packed_direct_free_active.lua -- direct packed callbacks are
-- active too: free() inside them is rejected.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F600P { char c; int i; } __attribute__((packed));
]]

ffi.callback_error()
local p = ffi.new("struct F600P", {1, 2})
local f
f = ffi.callback("int (struct F600P, int)", function (v, n)
  f:free()
  return n
end)

do H.eq(f(p, 5), 0, "reentrant free rejected") end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                   1, true) ~= nil, "error message")
end

do
  f:set(function (v, n) return v.c + n end)
  H.eq(f(p, 3), 4, "recovered callback")
end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct F600P, int)",
                         function (v, n) return v.i + n end)
  H.eq(g(p, 1), 3, "new packed callback")
  g:free()
end

print("ffi/600_ffi_packed_direct_free_active ok")
