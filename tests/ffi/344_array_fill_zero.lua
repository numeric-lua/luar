-- ffi/344_array_fill_zero.lua -- nil source zero-fills the element bytes.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F344_Item;
]]

do
  local a = ffi.new("double[3]", {1, 2, 3})
  H.eq(ffi.array_fill(a, nil), a, "nil returns destination")
  H.eq(a[0], 0.0, "double zero first")
  H.eq(a[2], 0.0, "double zero last")
end

do
  local a = ffi.new("int64_t[2]", {1, 2})
  ffi.array_fill(a, nil, 1, 1)
  H.check(a[0] == ffi.new("int64_t", 1), "int64 zero start")
  H.check(a[1] == ffi.new("int64_t", 0), "int64 zero tail")
end

do
  local a = ffi.new("_Bool[2]", {true, true})
  ffi.array_fill(a, nil)
  H.eq(a[0], false, "bool zero first")
  H.eq(a[1], false, "bool zero last")
end

do
  local a = ffi.new("int *[2]")
  a[0], a[1] = ffi.cast("int *", 1), ffi.cast("int *", 2)
  ffi.array_fill(a, nil)
  H.eq(a[0], nil, "pointer zero first")
  H.eq(a[1], nil, "pointer zero last")
end

do
  local a = ffi.new("F344_Item[2]", {{x = 3, y = 4.5}, {x = 5, y = 6.5}})
  ffi.array_fill(a, nil)
  H.eq(a[0].x, 0, "struct zero x")
  H.eq(a[1].y, 0.0, "struct zero y")
  local p = ffi.cast("F344_Item *", a)
  H.raises(function () ffi.array_fill(p, nil) end, "count required")
  H.raises(function () ffi.array_fill(a, nil, 3) end, "count exceeds array")
  H.raises(function () ffi.array_fill(ffi.cast("F344_Item *", 0), nil, 1) end,
           "NULL pointer")
end

print("ffi/344_array_fill_zero ok")
