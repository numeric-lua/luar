-- ffi/327_array_string.lua -- bounded string extraction from 1-byte arrays.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[7]", "abcdef")
  H.eq(ffi.array_string(a), "abcdef\0", "char full includes NUL")
  H.eq(ffi.array_string(a, 6), "abcdef", "char full without NUL")
  H.eq(ffi.array_string(a, 3), "abc", "char prefix")
  H.eq(ffi.array_string(a, 3, 2), "cde", "char offset")
  H.eq(ffi.array_string(a, 0, 7), "", "empty tail")
end

do
  local a = ffi.new("uint8_t[4]", {65, 0, 66, 67})
  local s = ffi.array_string(a)
  H.eq(#s, 4, "embedded NUL length")
  H.eq(s:byte(1), 65, "embedded NUL first")
  H.eq(s:byte(2), 0, "embedded NUL byte")
  H.eq(s:byte(4), 67, "embedded NUL last")
end

do
  local a = ffi.new("int8_t[3]", {-1, 2, 3})
  local s = ffi.array_string(a)
  H.eq(s:byte(1), 255, "signed byte wraps")
  H.eq(s:byte(2), 2, "signed byte second")
end

do
  local a = ffi.new("char[5]", "hello")
  local p = ffi.cast("char *", a)
  H.eq(ffi.array_string(p, 3, 1), "ell", "pointer count and offset")
  H.raises(function () ffi.array_string(p) end, "count required")
  H.raises(function () ffi.array_string(ffi.cast("char *", 0), 1) end,
           "NULL pointer")
end

do
  local a = ffi.new("char[3]", "abc")
  H.raises(function () ffi.array_string(a, 4) end, "count exceeds array")
  H.raises(function () ffi.array_string(a, 1, 4) end, "offset exceeds array")
  H.raises(function () ffi.array_string(ffi.new("int16_t[2]")) end,
           "1%-byte integer")
  H.raises(function () ffi.array_string(ffi.new("_Bool[2]")) end,
           "1%-byte integer")
end

print("ffi/327_array_string ok")
