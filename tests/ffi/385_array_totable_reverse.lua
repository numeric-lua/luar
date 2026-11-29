-- ffi/385_array_totable_reverse.lua -- negative strides for materialisers.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[10]")
for i = 0, 9 do a[i] = i end

do
  local t = ffi.array_totable(a, nil, 9, -1)
  H.eq(#t, 10, "reverse full count")
  H.eq(t[1], 9, "reverse full first")
  H.eq(t[10], 0, "reverse full last")
end

do
  local t = ffi.array_totable(a, 3, 8, -2)
  H.eq(#t, 3, "reverse step count")
  H.eq(t[1], 8, "reverse step first")
  H.eq(t[2], 6, "reverse step second")
  H.eq(t[3], 4, "reverse step third")
end

do
  local t = ffi.array_number_table(a, 3, 5, -2)
  H.eq(t[1], 5, "reverse number first")
  H.eq(t[2], 3, "reverse number second")
  H.eq(t[3], 1, "reverse number third")
end

do
  local p = ffi.cast("int *", a)
  local t = ffi.array_totable(p, 3, 7, -3)
  H.eq(t[1], 7, "pointer reverse first")
  H.eq(t[3], 1, "pointer reverse last")
  H.raises(function () ffi.array_totable(p) end, "count required")
end

do
  H.raises(function () ffi.array_totable(a, 1, 0, 0) end,
           "step must be non%-zero")
  H.raises(function () ffi.array_totable(a, 5, 3, -1) end,
           "range exceeds array")
  H.raises(function () ffi.array_number_table(a, 2, 0, -1) end,
           "range exceeds array")
end

print("ffi/385_array_totable_reverse ok")
