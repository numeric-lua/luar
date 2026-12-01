-- ffi/399_array_fill_reverse_default_offset.lua -- negative destination
-- steps with an omitted destination offset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[6]")
  ffi.array_fill(a, 9, nil, nil, 0, -2)
  local want = {0, 9, 0, 9, 0, 9}
  for i = 0, 5 do H.eq(a[i], want[i + 1], "scalar reverse default " .. i) end
end

do
  local a = ffi.new("int[6]")
  ffi.array_fill(a, {1, 2, 3}, nil, nil, 0, -2)
  local want = {0, 3, 0, 2, 0, 1}
  for i = 0, 5 do H.eq(a[i], want[i + 1], "table reverse default " .. i) end
end

do
  local a = ffi.new("char[6]")
  ffi.array_fill(a, "abc", nil, nil, 0, -2)
  H.eq(a[1], string.byte("c"), "string reverse default c")
  H.eq(a[3], string.byte("b"), "string reverse default b")
  H.eq(a[5], string.byte("a"), "string reverse default a")
end

do
  local src = ffi.new("int[3]", {4, 5, 6})
  local a = ffi.new("int[6]")
  ffi.array_fill(a, src, nil, nil, 0, -2)
  H.eq(a[1], 6, "cdata reverse default first")
  H.eq(a[3], 5, "cdata reverse default second")
  H.eq(a[5], 4, "cdata reverse default third")
end

do
  local a = ffi.new("int[6]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(p, 9, nil, nil, 0, -2) end,
           "offset required for a negative pointer step")
end

print("ffi/399_array_fill_reverse_default_offset ok")
