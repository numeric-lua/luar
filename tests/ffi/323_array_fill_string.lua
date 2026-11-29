-- ffi/323_array_fill_string.lua -- string sources for ffi.array_fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[6]")
  H.eq(ffi.array_fill(a, "abc"), a, "string returns destination")
  H.eq(ffi.string(a), "abc", "char bytes")
  H.eq(a[3], 0, "char tail untouched")
end

do
  local a = ffi.new("uint8_t[4]")
  ffi.array_fill(a, "\1\2\3")
  H.eq(a[0], 1, "uint8 first")
  H.eq(a[1], 2, "uint8 second")
  H.eq(a[2], 3, "uint8 third")
  H.eq(a[3], 0, "uint8 tail")
end

do
  local a = ffi.new("char[6]")
  ffi.array_fill(a, "abcdef", 3)
  H.eq(ffi.string(a), "abc", "count prefix")
end

do
  local a = ffi.new("char[6]")
  ffi.array_fill(a, "abcdef", 2, 1, 3)
  H.eq(a[0], 0, "offset untouched")
  H.eq(a[1], string.byte("d"), "source offset first")
  H.eq(a[2], string.byte("e"), "source offset second")
  H.eq(a[3], 0, "offset tail")
end

do
  local a = ffi.new("int32_t[2]")
  H.raises(function () ffi.array_fill(a, "ab") end, "requires a char array")
  H.raises(function () ffi.array_fill(ffi.new("char[2]"), "abc") end,
           "range exceeds array")
  H.raises(function () ffi.array_fill(ffi.new("char[2]"), "a", 1, 0, 2) end,
           "source range exceeds string")
  H.raises(function () ffi.array_fill(ffi.cast("char *", 0), "a") end,
           "NULL pointer")
end

print("ffi/323_array_fill_string ok")
