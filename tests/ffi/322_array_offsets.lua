-- ffi/322_array_offsets.lua -- zero-based read offsets for bulk array APIs.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int32_t[5]", {1, 2, 3, 4, 5})

-- array_totable starts at the requested element and defaults to the rest.
local t = ffi.array_totable(a, nil, 2)
H.eq(#t, 3, "totable offset length")
H.eq(t[1], 3, "totable offset first")
H.eq(t[3], 5, "totable offset last")
H.eq(#ffi.array_totable(a, 0, 4), 0, "totable empty offset")

-- array_iter keeps 1-based loop indexes relative to the slice.
local sum, seen = 0, 0
for i, v in ffi.array_iter(a, 2, 1) do
  seen = seen + 1
  H.eq(i, seen, "iter offset index")
  sum = sum + v
end
H.eq(seen, 2, "iter offset count")
H.eq(sum, 5, "iter offset values")

-- array_values and array_numbers accept the same offset.
local vsum = 0
for v in ffi.array_values(a, 3, 2) do vsum = vsum + v end
H.eq(vsum, 12, "values offset sum")
local nsum = 0
for v in ffi.array_numbers(a, nil, 3) do nsum = nsum + v end
H.eq(nsum, 9, "numbers offset sum")

-- array_number_table accepts the same offset.
local nt = ffi.array_number_table(a, 2, 1)
H.eq(#nt, 2, "number_table offset length")
H.eq(nt[1], 2, "number_table offset first")
H.eq(nt[2], 3, "number_table offset second")

-- Pointer sources keep their explicit count and can start later.
local p = ffi.cast("int32_t *", a)
local psum = 0
for _, v in ffi.array_iter(p, 2, 2) do psum = psum + v end
H.eq(psum, 7, "pointer iter offset")
H.eq(ffi.array_totable(p, 2, 3)[1], 4, "pointer totable offset")

H.raises(function () ffi.array_totable(a, 1, -1) end,
         "offset must be non%-negative")
H.raises(function () ffi.array_totable(a, 1, 6) end,
         "offset exceeds array")
H.raises(function () ffi.array_totable(a, 3, 3) end,
         "count exceeds array")
H.raises(function () ffi.array_iter(p) end, "count required")
H.raises(function () ffi.array_numbers(ffi.new("_Bool[2]"), 1, 0) end,
         "not numeric")

print("ffi/322_array_offsets ok")
