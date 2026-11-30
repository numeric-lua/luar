-- ffi/394_array_fill_source_reverse_offset.lua -- negative source steps
-- default the source offset to the last element.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[3]")
  ffi.array_fill(a, {1, 2, 3}, 3, 0, nil, 1, -1)
  H.eq(a[0], 3, "table reverse source first")
  H.eq(a[1], 2, "table reverse source second")
  H.eq(a[2], 1, "table reverse source third")
end

do
  local a = ffi.new("char[3]")
  ffi.array_fill(a, "abc", 3, 0, nil, 1, -1)
  H.eq(a[0], string.byte("c"), "string reverse source first")
  H.eq(a[1], string.byte("b"), "string reverse source second")
  H.eq(a[2], string.byte("a"), "string reverse source third")
end

do
  local src = ffi.new("int[4]", {0, 1, 2, 3})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, src, 2, 0, nil, 1, -2)
  H.eq(a[0], 3, "cdata reverse source first")
  H.eq(a[1], 1, "cdata reverse source second")
end

do
  local a = ffi.new("int[4]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(a, p, 2, 0, nil, 1, -1) end,
           "source offset required for a negative pointer step")
end

do
  local src = ffi.new("int[4]", {0, 1, 2, 3})
  local a = ffi.new("int[6]")
  ffi.array_fill(a, src, 2, 5, nil, -2, -2)
  H.eq(a[3], 1, "combined reverse first")
  H.eq(a[5], 3, "combined reverse second")
end

print("ffi/394_array_fill_source_reverse_offset ok")
