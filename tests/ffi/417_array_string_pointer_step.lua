-- ffi/417_array_string_pointer_step.lua -- strided string extraction from
-- pointer sources with explicit counts.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("char[6]")
for i = 0, 5 do a[i] = string.byte("abcdef", i + 1) end
local p = ffi.cast("char *", a)

do
  H.eq(ffi.array_string(p, 3, 0, 2), "ace", "pointer string step2")
  H.eq(ffi.array_string(p, 3, 1, 2), "bdf", "pointer string step2 offset")
end

do
  H.eq(ffi.array_string(p, 3, 5, -2), "fdb", "pointer reverse string")
  H.eq(ffi.array_cstring(p, 3, 5, -2), "fdb", "pointer reverse cstring")
end

do
  H.eq(ffi.array_cstring(p, 3, 0, 2), "ace", "pointer cstring step2")
  H.eq(ffi.array_cstring(p, 3, 1, 2), "bdf", "pointer cstring offset")
end

do
  H.eq(ffi.array_string(p, 0, 0, 2), "", "pointer zero string")
  H.eq(ffi.array_cstring(p, 0, 0, 2), "", "pointer zero cstring")
end

do
  H.raises(function () ffi.array_string(p, nil, 0, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_cstring(p, nil, 0, 2) end,
           "count required for a pointer")
end

print("ffi/417_array_string_pointer_step ok")
