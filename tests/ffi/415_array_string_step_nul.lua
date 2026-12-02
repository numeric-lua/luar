-- ffi/415_array_string_step_nul.lua -- explicit counts may include the
-- trailing NUL, including on strided samples.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("char[6]")
for i = 0, 4 do a[i] = string.byte("abcde", i + 1) end

do
  local s = ffi.array_string(a, 6, 0, 1)
  H.eq(#s, 6, "string count includes NUL")
  H.eq(s:sub(1, 5), "abcde", "string bytes before NUL")
  H.eq(s:byte(6), 0, "string trailing NUL")
end

do
  local s = ffi.array_string(a, 3, 0, 2)
  H.eq(#s, 3, "strided string count")
  H.eq(s, "ace", "strided string bytes")
end

do
  local b = ffi.new("char[5]")
  b[0], b[2], b[4] = string.byte("x"), 0, string.byte("z")
  H.eq(ffi.array_string(b, 3, 0, 2):byte(2), 0,
       "strided string embedded NUL")
  H.eq(ffi.array_cstring(b, 3, 0, 2), "x",
       "cstring stops at strided NUL")
end

do
  local p = ffi.cast("char *", a)
  H.raises(function () ffi.array_string(p, nil, 0, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_cstring(p, nil, 0, 2) end,
           "count required for a pointer")
end

do
  H.raises(function () ffi.array_string(a, 7, 0, 1) end,
           "count exceeds array")
  H.raises(function () ffi.array_string(a, 3, 0, 0) end,
           "step must be non%-zero")
end

print("ffi/415_array_string_step_nul ok")
