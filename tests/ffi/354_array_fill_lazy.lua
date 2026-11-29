-- ffi/354_array_fill_lazy.lua -- explicit count allows __index-backed tables
-- without a raw sequence length.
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
  ffi.array_fill(a, lazy(3), 3)
  H.eq(a[0], 2, "lazy first")
  H.eq(a[2], 6, "lazy last")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, lazy(3), 2, 0, 1)
  H.eq(a[0], 4, "lazy source offset first")
  H.eq(a[1], 6, "lazy source offset second")
end

do
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, {1}, 2) end,
           "source range exceeds table")
  H.eq(a[0], 9, "plain short source first")
  H.eq(a[1], 9, "plain short source second")
end

do
  local a = ffi.new("int[3]", {9, 9, 9})
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1 elseif k == 2 then return 2 end
    end,
  })
  H.raises(function () ffi.array_fill(a, t, 3) end, "cannot convert nil")
  H.eq(a[0], 9, "lazy nil atomic first")
  H.eq(a[2], 9, "lazy nil atomic last")
end

do
  local a = ffi.new("int[2]")
  local t = setmetatable({1, 2}, {__len = function () return 2 end})
  ffi.array_fill(a, t)
  H.eq(a[0], 1, "plain metatable fast first")
  H.eq(a[1], 2, "plain metatable fast second")
end

print("ffi/354_array_fill_lazy ok")
