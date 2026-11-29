-- ffi/346_array_fill_zero_soff.lua -- a zero-length fill ignores src_offset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[3]", {7, 8, 9})

H.eq(ffi.array_fill(a, nil, 0, 0, 1), a, "nil zero soff")
H.eq(ffi.array_fill(a, 5, 0, 0, 1), a, "number zero soff")
H.eq(ffi.array_fill(a, true, 0, 0, 1), a, "bool zero soff")
H.eq(ffi.array_fill(a, ffi.new("int", 5), 0, 0, 1), a,
     "cdata scalar zero soff")
H.eq(a[0], 7, "zero soff start unchanged")
H.eq(a[2], 9, "zero soff tail unchanged")

H.raises(function () ffi.array_fill(a, 5, 1, 0, 1) end,
         "source offset requires an array source")
H.raises(function () ffi.array_fill(a, nil, 1, 0, 1) end,
         "source offset requires an array source")
H.raises(function () ffi.array_fill(a, ffi.new("int", 5), 1, 0, 1) end,
         "source offset requires an array source")

do
  ffi.array_fill(a, {1, 2}, 1, 0, 1)
  H.eq(a[0], 2, "table offset still valid")
  local src = ffi.new("int[2]", {3, 4})
  ffi.array_fill(a, src, 1, 0, 1)
  H.eq(a[0], 4, "cdata array offset still valid")
end

print("ffi/346_array_fill_zero_soff ok")
