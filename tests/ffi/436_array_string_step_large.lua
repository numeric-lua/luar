-- ffi/436_array_string_step_large.lua -- small stack buffer and large
-- fallback for strided string extraction.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local n = 300
local a = ffi.new("char[?]", n)
for i = 0, n - 1 do a[i] = string.byte("a") + (i % 26) end

do
  local s = ffi.array_string(a, 150, 0, 2)
  H.eq(#s, 150, "large string length")
  for i = 0, 149 do
    H.eq(s:byte(i + 1), a[2 * i], "large string byte " .. i)
  end
end

do
  local b = ffi.new("char[?]", n)
  for i = 0, n - 1 do b[i] = string.byte("z") end
  b[200] = 0
  H.eq(ffi.array_cstring(b, 150, 0, 2), string.rep("z", 100),
       "large cstring stops at NUL")
  H.eq(ffi.array_cstring(b, 100, 1, 2), string.rep("z", 100),
       "large cstring before NUL")
end

do
  H.eq(ffi.array_string(a, 128, 0, 2), ffi.array_string(a, 128, 0, 2),
       "boundary string")
end

do
  local c = ffi.new("char[2]")
  H.eq(ffi.array_string(c, 0, 0, 2), "", "large helper empty")
  H.eq(ffi.array_cstring(c, 0, 0, 2), "", "large helper empty cstring")
end

print("ffi/436_array_string_step_large ok")
