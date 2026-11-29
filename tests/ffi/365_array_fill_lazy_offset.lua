-- ffi/365_array_fill_lazy_offset.lua -- lazy default destination offset bounds.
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
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, lazy(3), nil, 3) end,
           "offset exceeds array")
  H.eq(a[0], 9, "lazy offset error first")
  H.eq(a[1], 9, "lazy offset error second")
end

do
  local a = ffi.new("int[2]", {9, 9})
  H.eq(ffi.array_fill(a, lazy(3), nil, 2), a, "lazy offset at end")
  H.eq(a[0], 9, "lazy offset at end first")
  H.eq(a[1], 9, "lazy offset at end second")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, lazy(3), nil, 1)
  H.eq(a[0], 9, "lazy offset fill start")
  H.eq(a[1], 2, "lazy offset fill first")
  H.eq(a[3], 6, "lazy offset fill last")
end

do
  local t = lazy(2)
  local p = ffi.cast("int *", 0)
  H.raises(function () ffi.array_fill(p, t) end, "count required")
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[0], 2, "lazy pointer count first")
  H.eq(a[1], 4, "lazy pointer count second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 1 then return 1 end end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, t) end, "cannot convert nil")
  H.eq(a[0], 9, "lazy offset nil atomic first")
  H.eq(a[1], 9, "lazy offset nil atomic second")
end

print("ffi/365_array_fill_lazy_offset ok")
