-- ffi/425_array_fill_aggregate_single_step.lua -- one-element aggregate
-- cdata sources in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F425_Item;
typedef union { int i; double d; } F425_Word;
typedef struct { int z; } F425_Other;
]]

do
  local s = ffi.new("F425_Item", {x = 3, y = 4.5})
  local a = ffi.new("F425_Item[3]")
  ffi.array_fill(a, s, 1, 1, 0, 2)
  H.eq(a[1].x, 3, "aggregate single x")
  H.eq(a[1].y, 4.5, "aggregate single y")
  H.eq(a[0].x, 0, "aggregate single start")
end

do
  local u = ffi.new("F425_Word")
  u.i = 9
  local a = ffi.new("F425_Word[3]")
  ffi.array_fill(a, u, 1, 2, 0, 2)
  H.eq(a[2].i, 9, "union single")
end

do
  local s = ffi.new("F425_Item", {x = 6, y = 7.5})
  local a = ffi.new("F425_Item[4]")
  ffi.array_fill(a, s, 1, 3, 0, -2)
  H.eq(a[3].x, 6, "aggregate reverse target")
  H.eq(a[1].x, 0, "aggregate reverse tail")
end

do
  local bad = ffi.new("F425_Other", {z = 1})
  local a = ffi.new("F425_Item[2]")
  H.raises(function () ffi.array_fill(a, bad, 1, 1, 0, 2) end,
           "cannot convert")
  H.eq(a[1].x, 0, "aggregate mismatch atomic")
end

do
  local s = ffi.new("F425_Item", {x = 1, y = 2})
  local a = ffi.new("F425_Item[1]")
  H.raises(function () ffi.array_fill(a, s, 1, 1, 0, 2) end,
           "range exceeds array")
end

print("ffi/425_array_fill_aggregate_single_step ok")
