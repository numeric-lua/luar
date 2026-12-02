-- ffi/411_array_fill_lazy_reverse.lua -- negative source steps with lazy
-- tables need an explicit source offset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function lazy ()
  return setmetatable({}, {
    __index = function (_, k) if k >= 1 then return k end end,
  })
end

do
  local a = ffi.new("int[2]")
  H.raises(function () ffi.array_fill(a, lazy(), 2, 0, nil, 1, -1) end,
           "source offset required for a lazy table")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, lazy(), 2, 0, 5, 1, -1)
  H.eq(a[0], 6, "lazy reverse first")
  H.eq(a[1], 5, "lazy reverse second")
end

do
  local a = ffi.new("int[2]")
  ffi.array_fill(a, lazy(), 2, 0, nil, 1, 1)
  H.eq(a[0], 1, "lazy forward first")
  H.eq(a[1], 2, "lazy forward second")
end

do
  local t = setmetatable({}, {
    __len = function () return 4 end,
    __index = function (_, k) return k * 10 end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2, 0, nil, 1, -2)
  H.eq(a[0], 40, "lazy len reverse first")
  H.eq(a[1], 20, "lazy len reverse second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 5 then return 1 elseif k == 3 then return "bad" end
    end,
  })
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, t, 2, 0, 5, 1, -2) end,
           "cannot convert")
  H.eq(a[0], 7, "lazy reverse atomic")
end

print("ffi/411_array_fill_lazy_reverse ok")
