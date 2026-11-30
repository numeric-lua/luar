-- ffi/396_array_string_step.lua -- strided string extraction.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("char[6]")
for i = 0, 5 do a[i] = string.byte("abcdef", i + 1) end

do
  H.eq(ffi.array_string(a, nil, 0, 2), "ace", "string step2")
  H.eq(ffi.array_string(a, 3, 1, 2), "bdf", "string step2 offset")
end

do
  H.eq(ffi.array_string(a, nil, nil, -2), "fdb", "string reverse default")
  H.eq(ffi.array_string(a, 2, 4, -3), "eb", "string reverse count")
end

do
  H.eq(ffi.array_cstring(a, nil, 0, 2), "ace", "cstring step2")
  H.eq(ffi.array_cstring(a, nil, nil, -2), "fdb", "cstring reverse")
end

do
  local b = ffi.new("char[6]")
  for i = 0, 5 do b[i] = string.byte("abcdef", i + 1) end
  b[2] = 0
  H.eq(ffi.array_cstring(b, nil, 0, 1), "ab", "cstring stops at NUL")
  H.eq(ffi.array_cstring(b, nil, 2, 2), "", "cstring strided NUL")
  b[2] = string.byte("c")
  H.eq(ffi.array_cstring(b, nil, 1, 2), "bdf", "cstring step2 offset")
end

do
  local p = ffi.cast("char *", a)
  H.raises(function () ffi.array_string(p, nil, 0, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_string(p, 3, 0, 0) end,
           "step must be non%-zero")
end

print("ffi/396_array_string_step ok")
