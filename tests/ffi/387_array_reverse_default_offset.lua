-- ffi/387_array_reverse_default_offset.lua -- negative strides start at
-- the last element when the offset is omitted.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[6]")
for i = 0, 5 do a[i] = i end

do
  local want = {5, 4, 3, 2, 1, 0}
  local n = 0
  for i, v in ffi.array_iter(a, nil, nil, -1) do
    n = n + 1
    H.eq(i, n, "default reverse iter index")
    H.eq(v, want[n], "default reverse iter value")
  end
  H.eq(n, 6, "default reverse iter count")
end

do
  local sum = 0
  for v in ffi.array_values(a, 3, nil, -2) do sum = sum + v end
  H.eq(sum, 9, "default reverse values sum")
end

do
  local sum = 0
  for v in ffi.array_numbers(a, nil, nil, -3) do sum = sum + v end
  H.eq(sum, 7, "default reverse numbers sum")
end

do
  local t = ffi.array_totable(a, nil, nil, -2)
  H.eq(#t, 3, "default reverse totable count")
  H.eq(t[1], 5, "default reverse totable first")
  H.eq(t[3], 1, "default reverse totable last")
  local u = ffi.array_number_table(a, 2, nil, -1)
  H.eq(u[1], 5, "default reverse number first")
  H.eq(u[2], 4, "default reverse number second")
end

do
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_iter(p, 2, nil, -1) end,
           "offset required for a negative pointer step")
  H.raises(function () ffi.array_totable(p, 2, nil, -2) end,
           "offset required for a negative pointer step")
  local it = ffi.array_iter(p, 2, 5, -1)
  local i, v = it()
  H.eq(i, 1, "pointer explicit reverse index")
  H.eq(v, 5, "pointer explicit reverse value")
end

print("ffi/387_array_reverse_default_offset ok")
