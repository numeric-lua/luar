-- ffi/347_array_fill_zero_early.lua -- count == 0 skips all source checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[3]", {7, 8, 9})

H.eq(ffi.array_fill(a, {1, 2}, 0, 0, 999), a, "table zero ignores soff")
H.eq(ffi.array_fill(a, "abc", 0, 0, 999), a, "string zero ignores soff")
H.eq(ffi.array_fill(a, ffi.new("float[1]"), 0, 0, 999), a,
     "cdata zero ignores type/soff")
H.eq(ffi.array_fill(a, 5, 0, 0, 999), a, "scalar zero ignores soff")
H.eq(ffi.array_fill(a, nil, 0, 0, 999), a, "nil zero ignores soff")

H.eq(a[0], 7, "zero fill start unchanged")
H.eq(a[2], 9, "zero fill tail unchanged")

H.raises(function () ffi.array_fill(a, {1}, 0, 4) end,
         "offset exceeds array")
H.raises(function () ffi.array_fill(a, {1}, 1, 0, 999) end,
         "source range exceeds table")
H.raises(function () ffi.array_fill(a, "a", 1, 0, 999) end,
         "source range exceeds string")
H.raises(function () ffi.array_fill(a, 5, 1, 0, 999) end,
         "source offset requires an array source")

print("ffi/347_array_fill_zero_early ok")
