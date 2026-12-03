-- ffi/432_array_fill_string_single_step.lua -- one-element string sources
-- in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "x", 1, 1, 0, 2)
  H.eq(a[1], string.byte("x"), "string single first")
end

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "abc", 1, 2, 2, 2)
  H.eq(a[2], string.byte("c"), "string single last")
end

do
  local a = ffi.new("char[3]")
  ffi.array_fill(a, "a", 1, 2, 1, 2)
  H.eq(a[2], 0, "string single trailing NUL")
end

do
  local a = ffi.new("char[4]")
  ffi.array_fill(a, "z", 1, 3, 0, -2)
  H.eq(a[3], string.byte("z"), "string single reverse")
  H.eq(a[1], 0, "string single reverse tail")
end

do
  local a = ffi.new("char[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, "ab", 1, 0, 3, 2) end,
           "source range exceeds string")
  H.eq(a[0], 7, "string single atomic")
  H.raises(function () ffi.array_fill(ffi.new("int[2]"), "x", 1) end,
           "string source requires a char array")
end

print("ffi/432_array_fill_string_single_step ok")
