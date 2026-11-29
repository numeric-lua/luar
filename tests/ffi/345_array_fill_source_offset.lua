-- ffi/345_array_fill_source_offset.lua -- src_offset is only meaningful for
-- table/string/cdata-array sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[4]")

H.raises(function () ffi.array_fill(a, nil, 2, 0, 1) end,
         "source offset requires an array source")
H.raises(function () ffi.array_fill(a, 7, 2, 0, 1) end,
         "source offset requires an array source")
H.raises(function () ffi.array_fill(a, true, 2, 0, 1) end,
         "source offset requires an array source")
H.raises(function () ffi.array_fill(a, ffi.new("int", 3), 2, 0, 1) end,
         "source offset requires an array source")

do
  ffi.array_fill(a, {1, 2, 3}, 2, 0, 1)
  H.eq(a[0], 2, "table source offset")
  H.eq(a[1], 3, "table source offset second")
end

do
  local src = ffi.new("int[3]", {4, 5, 6})
  ffi.array_fill(a, src, 2, 1, 1)
  H.eq(a[1], 5, "cdata source offset")
  H.eq(a[2], 6, "cdata source offset second")
end

do
  local cs = ffi.new("char[6]", "abcdef")
  local bytes = ffi.new("char[4]")
  ffi.array_fill(bytes, cs, 3, 0, 2)
  H.eq(ffi.string(bytes, 3), "cde", "char source offset")
end

do
  local str = ffi.new("char[4]")
  ffi.array_fill(str, "abcdef", 2, 0, 2)
  H.eq(ffi.string(str, 2), "cd", "string source offset")
end

print("ffi/345_array_fill_source_offset ok")
