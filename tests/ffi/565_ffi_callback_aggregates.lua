-- ffi/565_ffi_callback_aggregates.lua -- ffi.callback with aggregates.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F565Pair { int x; int y; };
]]

do
  local f = ffi.callback("struct F565Pair (struct F565Pair)",
                         function (s) return ffi.new("struct F565Pair", {s.y, s.x}) end)
  local r = f(ffi.new("struct F565Pair", {1, 2}))
  H.eq(r.x, 2, "swapped x")
  H.eq(r.y, 1, "swapped y")
end

do
  local f = ffi.callback("int (struct F565Pair *)", function (p) return p.x + p.y end)
  local s = ffi.new("struct F565Pair", {3, 4})
  H.eq(f(s), 7, "pointer aggregate")
end

do
  local f = ffi.callback("int (int[3])", function (a) return a[0] + a[2] end)
  local arr = ffi.new("int[3]", {5, 6, 7})
  H.eq(f(arr), 12, "array aggregate")
end

do
  local f = ffi.callback("struct F565Pair (void)",
                         function () return ffi.new("struct F565Pair", {8, 9}) end)
  local r = f()
  H.eq(r.x, 8, "zero-arg aggregate x")
  H.eq(r.y, 9, "zero-arg aggregate y")
end

do
  local f = ffi.callback("int (int)", function () error("agg565") end)
  H.eq(f(1), 0, "aggregate callback error")
  H.check(ffi.callback_error():find("agg565", 1, true) ~= nil, "error reported")
end

print("ffi/565_ffi_callback_aggregates ok")
