-- ffi/338_array_fill_type_check.lua -- raw aggregate/pointer copies require
-- the exact same CType, not merely the same size.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; } F338_A;
typedef struct { float y; } F338_B;
typedef union { int i; float f; } F338_UA;
typedef union { char c[4]; } F338_UB;
typedef int F338_I;
typedef float F338_F;
]]

do
  local a = ffi.new("F338_A[2]")
  local b = ffi.new("F338_B[2]", {{y = 1.5}})
  H.raises(function () ffi.array_fill(a, b) end,
           "incompatible source element type")
  H.eq(a[0].x, 0, "struct mismatch leaves destination")
end

do
  local a = ffi.new("F338_A[3]")
  local b = ffi.new("F338_A[2]", {{x = 4}, {x = 5}})
  ffi.array_fill(a, b, 2, 1)
  H.eq(a[1].x, 4, "same struct first")
  H.eq(a[2].x, 5, "same struct second")
  H.eq(a[0].x, 0, "same struct start")
end

do
  local a = ffi.new("F338_UA[2]")
  local b = ffi.new("F338_UB[2]", {{c = {1, 2, 3, 4}}})
  H.raises(function () ffi.array_fill(a, b) end,
           "incompatible source element type")
end

do
  local a = ffi.new("F338_I[2][2]")
  local b = ffi.new("F338_F[2][2]")
  H.raises(function () ffi.array_fill(a, b) end,
           "incompatible source element type")
end

do
  local a = ffi.new("F338_I *[2]")
  local b = ffi.new("F338_F *[2]")
  H.raises(function () ffi.array_fill(a, b) end,
           "incompatible source element type")
  local c = ffi.new("F338_I *[2]")
  local d = ffi.new("F338_I *[2]")
  ffi.array_fill(c, d)
  H.eq(c[0], nil, "same pointer type")
end

print("ffi/338_array_fill_type_check ok")
