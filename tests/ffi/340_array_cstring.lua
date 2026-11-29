-- ffi/340_array_cstring.lua -- bounded NUL-terminated string extraction.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[8]", "abc")
  H.eq(ffi.array_cstring(a), "abc", "cstring stops at NUL")
  H.eq(ffi.array_cstring(a, 8), "abc", "cstring explicit full")
end

do
  local a = ffi.new("char[4]", {string.byte("a"), string.byte("b"),
                               string.byte("c"), string.byte("d")})
  H.eq(ffi.array_cstring(a), "abcd", "cstring without NUL")
end

do
  local a = ffi.new("char[6]", "abcdef")
  H.eq(ffi.array_cstring(a, 3), "abc", "cstring max prefix")
  H.eq(ffi.array_cstring(a, 0), "", "cstring empty")
end

do
  local a = ffi.new("char[8]", "xxabc")
  H.eq(ffi.array_cstring(a, 5, 2), "abc", "cstring offset")
  H.eq(ffi.array_cstring(a, 1, 2), "a", "cstring offset max")
  local p = ffi.cast("char *", a)
  H.eq(ffi.array_cstring(p, 4, 2), "abc", "cstring pointer offset")
end

do
  local a = ffi.new("char[3]", "ab")
  H.raises(function () ffi.array_cstring(ffi.cast("char *", a)) end,
           "count required")
  H.raises(function () ffi.array_cstring(ffi.cast("char *", 0), 1) end,
           "NULL pointer")
  H.raises(function () ffi.array_cstring(a, 4) end, "count exceeds array")
  H.raises(function () ffi.array_cstring(ffi.new("int16_t[2]")) end,
           "1%-byte integer")
end

print("ffi/340_array_cstring ok")
