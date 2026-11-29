-- ffi/363_array_fill_lazy_default.lua -- __index table without __len fills
-- the destination range when count is omitted.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function lazy (n)
  return setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= n then return k * 2 end
    end,
  })
end

do
  local a = ffi.new("int[3]")
  ffi.array_fill(a, lazy(3))
  H.eq(a[0], 2, "lazy default first")
  H.eq(a[2], 6, "lazy default last")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, lazy(3), nil, 0, 1)
  H.eq(a[0], 4, "lazy default source offset first")
  H.eq(a[1], 6, "lazy default source offset second")
end

do
  local a = ffi.new("int[2]", {9, 9})
  ffi.array_fill(a, {})
  H.eq(a[0], 9, "plain empty first")
  H.eq(a[1], 9, "plain empty second")
end

do
  local p = ffi.cast("int *", 0)
  local t = lazy(2)
  H.raises(function () ffi.array_fill(p, t) end, "count required")
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[0], 2, "pointer lazy with count first")
  H.eq(a[1], 4, "pointer lazy with count second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1 end
    end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, t) end, "cannot convert nil")
  H.eq(a[0], 9, "lazy default nil atomic first")
  H.eq(a[1], 9, "lazy default nil atomic second")
end

print("ffi/363_array_fill_lazy_default ok")
