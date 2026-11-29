-- ffi/341_array_fill_string_nul.lua -- explicit trailing NUL in string fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[4]", {65, 65, 65, 65})
  ffi.array_fill(a, "abc", 4)
  H.eq(a[0], string.byte("a"), "NUL fill first")
  H.eq(a[2], string.byte("c"), "NUL fill third")
  H.eq(a[3], 0, "NUL fill terminator")
end

do
  local a = ffi.new("char[4]", {65, 65, 65, 65})
  ffi.array_fill(a, "abc", 3)
  H.eq(a[3], 65, "default prefix leaves tail")
end

do
  local a = ffi.new("char[4]", {65, 65, 65, 65})
  ffi.array_fill(a, "abc", 4, 0, 0)
  H.eq(a[3], 0, "explicit source zero")
  ffi.array_fill(a, "abc", 2, 0, 2)
  H.eq(a[0], string.byte("c"), "source offset c")
  H.eq(a[1], 0, "source offset NUL")
end

do
  local a = ffi.new("char[2]")
  local p = ffi.cast("char *", a)
  ffi.array_fill(p, "a", 2)
  H.eq(a[0], string.byte("a"), "pointer NUL fill")
  H.eq(a[1], 0, "pointer NUL terminator")
end

do
  local a = ffi.new("char[8]")
  H.raises(function () ffi.array_fill(a, "abc", 5) end,
           "source range exceeds string")
  H.raises(function () ffi.array_fill(a, "abc", 1, 0, 4) end,
           "source range exceeds string")
  H.raises(function () ffi.array_fill(a, "abc", 1, 0, 5) end,
           "source range exceeds string")
end

print("ffi/341_array_fill_string_nul ok")
