-- ffi/382_array_totable_step.lua -- strided materialisation.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[10]")
for i = 0, 9 do a[i] = i end

do
  local t = ffi.array_totable(a, nil, 1, 3)
  H.eq(#t, 3, "step default count")
  H.eq(t[1], 1, "step first")
  H.eq(t[2], 4, "step second")
  H.eq(t[3], 7, "step third")
end

do
  local t = ffi.array_totable(a, 2, 0, 4)
  H.eq(#t, 2, "step explicit count")
  H.eq(t[1], 0, "step explicit first")
  H.eq(t[2], 4, "step explicit second")
end

do
  local t = ffi.array_number_table(a, 3, 2, 2)
  H.eq(t[1], 2, "number step first")
  H.eq(t[2], 4, "number step second")
  H.eq(t[3], 6, "number step third")
end

do
  local p = ffi.cast("int *", a)
  H.eq(ffi.array_totable(p, 3, 1, 3)[2], 4, "pointer step")
  H.raises(function () ffi.array_totable(p) end, "count required")
end

do
  H.raises(function () ffi.array_totable(a, 1, 0, 0) end,
           "step must be positive")
  H.raises(function () ffi.array_totable(a, 1, 0, -1) end,
           "step must be positive")
  H.raises(function () ffi.array_totable(a, 3, 8, 2) end,
           "range exceeds array")
end

print("ffi/382_array_totable_step ok")
