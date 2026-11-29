-- ffi/350_array_fill_pattern_double.lua -- doubling pattern fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F350_Item;
]]

do
  local a = ffi.new("int32_t[1000]")
  ffi.array_fill(a, 7)
  for i = 0, 999 do
    if a[i] ~= 7 then H.check(false, "int32 pattern at " .. i) end
  end
  H.eq(a[999], 7, "int32 pattern last")
end

do
  local a = ffi.new("double[999]")
  ffi.array_fill(a, 1.5)
  H.eq(a[0], 1.5, "double pattern first")
  H.eq(a[998], 1.5, "double pattern last")
end

do
  local a = ffi.new("F350_Item[5]")
  local s = ffi.new("F350_Item", {x = 3, y = 4.5})
  ffi.array_fill(a, s)
  for i = 0, 4 do
    H.eq(a[i].x, 3, "struct pattern x")
    H.eq(a[i].y, 4.5, "struct pattern y")
  end
end

do
  for _, n in ipairs({1, 2, 3, 4, 5}) do
    local a = ffi.new("uint16_t[?]", n)
    ffi.array_fill(a, 9)
    H.eq(a[0], 9, "small pattern first")
    H.eq(a[n - 1], 9, "small pattern last")
  end
end

do
  local a = ffi.new("int32_t[6]", {9, 9, 9, 9, 9, 9})
  ffi.array_fill(a, 4, 3, 2)
  H.eq(a[1], 9, "pattern start untouched")
  H.eq(a[2], 4, "pattern offset first")
  H.eq(a[4], 4, "pattern offset last")
  H.eq(a[5], 9, "pattern tail untouched")
  H.raises(function () ffi.array_fill(a, 4, 5, 2) end, "range exceeds array")
end

print("ffi/350_array_fill_pattern_double ok")
