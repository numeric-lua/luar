-- ffi/393_array_fill_source_step_default.lua -- default counts for strided
-- array_fill sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[4]")
  ffi.array_fill(a, {1, 2, 3, 4, 5}, nil, 0, 0, 1, 2)
  local want = {1, 3, 5, 0}
  for i = 0, 3 do H.eq(a[i], want[i + 1], "table default " .. i) end
end

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "abcdef", nil, 0, 0, 1, 2)
  H.eq(a[0], string.byte("a"), "string default first")
  H.eq(a[1], string.byte("c"), "string default second")
  H.eq(a[2], string.byte("e"), "string default third")
  H.eq(a[3], 0, "string default tail")
end

do
  local src = ffi.new("int[6]", {0, 1, 2, 3, 4, 5})
  local a = ffi.new("int[4]")
  ffi.array_fill(a, src, nil, 0, 0, 1, 2)
  local want = {0, 2, 4, 0}
  for i = 0, 3 do H.eq(a[i], want[i + 1], "cdata default " .. i) end
end

do
  local a = ffi.new("int[4]")
  ffi.array_fill(a, {1, 2, 3, 4, 5}, nil, 0, 4, 1, -2)
  H.eq(a[0], 5, "reverse table first")
  H.eq(a[1], 3, "reverse table second")
  H.eq(a[2], 1, "reverse table third")
  local b = ffi.new("char[4]")
  ffi.array_fill(b, "abcdef", nil, 0, 5, 1, -2)
  H.eq(b[0], string.byte("f"), "reverse string first")
  H.eq(b[1], string.byte("d"), "reverse string second")
  H.eq(b[2], string.byte("b"), "reverse string third")
end

do
  local a = ffi.new("int[8]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(p, p, nil, 0, 0, 1, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_fill(a, 1, nil, 0, 0, 1, 2) end,
           "source step requires an array source")
end

print("ffi/393_array_fill_source_step_default ok")
