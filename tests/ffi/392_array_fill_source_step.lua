-- ffi/392_array_fill_source_step.lua -- strided sources for array_fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[4]")
  ffi.array_fill(a, {1, 2, 3}, 2, 0, 0, 1, 2)
  H.eq(a[0], 1, "table source first")
  H.eq(a[1], 3, "table source second")
end

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "abcdef", 3, 0, 0, 1, 2)
  H.eq(a[0], string.byte("a"), "string source first")
  H.eq(a[1], string.byte("c"), "string source second")
  H.eq(a[2], string.byte("e"), "string source third")
end

do
  local src = ffi.new("int[6]", {0, 1, 2, 3, 4, 5})
  local a = ffi.new("int[4]")
  ffi.array_fill(a, src, 3, 0, 0, 1, 2)
  H.eq(a[0], 0, "cdata source first")
  H.eq(a[1], 2, "cdata source second")
  H.eq(a[2], 4, "cdata source third")
end

do
  local src = ffi.new("int[6]", {0, 1, 2, 3, 4, 5})
  local a = ffi.new("int[3]")
  ffi.array_fill(a, src, 3, 0, 5, 1, -2)
  H.eq(a[0], 5, "reverse source first")
  H.eq(a[1], 3, "reverse source second")
  H.eq(a[2], 1, "reverse source third")
  local b = ffi.new("int[6]")
  ffi.array_fill(b, src, 3, 5, 0, -2, 2)
  H.eq(b[1], 4, "double stride b1")
  H.eq(b[3], 2, "double stride b3")
  H.eq(b[5], 0, "double stride b5")
end

do
  local a = ffi.new("int[8]", {7, 7, 7, 7, 7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, {1, 2}, nil, 0, 0, 1, 2) end,
           "count required with a source step")
  H.raises(function () ffi.array_fill(a, 1, 2, 0, 0, 1, 2) end,
           "source step requires an array source")
  H.raises(function () ffi.array_fill(a, {1, 0, "bad"}, 2, 0, 0, 1, 2) end,
           "cannot convert")
  H.eq(a[0], 7, "source step error atomic")
end

print("ffi/392_array_fill_source_step ok")
