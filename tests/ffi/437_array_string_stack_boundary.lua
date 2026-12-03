-- ffi/437_array_string_stack_boundary.lua -- stack/heap boundary for
-- strided string extraction.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local n = 520
local a = ffi.new("char[?]", n)
for i = 0, n - 1 do a[i] = string.byte("a") + (i % 26) end

do
  local s = ffi.array_string(a, 256, 0, 2)
  H.eq(#s, 256, "stack boundary length")
  for i = 0, 255 do H.eq(s:byte(i + 1), a[2 * i], "stack byte " .. i) end
end

do
  local s = ffi.array_string(a, 257, 0, 2)
  H.eq(#s, 257, "heap boundary length")
  H.eq(s:byte(257), a[512], "heap last byte")
end

do
  local b = ffi.new("char[?]", n)
  for i = 0, n - 1 do b[i] = string.byte("z") end
  b[512] = 0
  H.eq(#ffi.array_cstring(b, 256, 0, 2), 256, "cstring stack full")
  H.eq(#ffi.array_cstring(b, 257, 0, 2), 256, "cstring heap stops")
end

do
  local s = ffi.array_string(a, 257, 1, 2)
  H.eq(s:byte(1), a[1], "heap offset first")
  H.eq(s:byte(257), a[513], "heap offset last")
end

print("ffi/437_array_string_stack_boundary ok")
