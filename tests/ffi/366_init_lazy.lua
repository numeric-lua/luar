-- ffi/366_init_lazy.lua -- ffi.new initializers from __index-only tables.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F366_Item;
]]

local function lazy (n, scale)
  return setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= n then return k * (scale or 1) end
    end,
  })
end

do
  local a = ffi.new("int[3]", lazy(3))
  H.eq(a[0], 1, "fixed lazy first")
  H.eq(a[2], 3, "fixed lazy last")
end

do
  local a = ffi.new("int[?]", 3, lazy(3, 2))
  H.eq(a[0], 2, "VLA lazy first")
  H.eq(a[2], 6, "VLA lazy last")
end

do
  local s = ffi.new("F366_Item", lazy(2, 3))
  H.eq(s.x, 3, "struct lazy x")
  H.eq(s.y, 6, "struct lazy y")
end

do
  local a = ffi.new("int[2][2]", setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return lazy(2, 1) elseif k == 2 then return lazy(2, 2) end
    end,
  }))
  H.eq(a[0][0], 1, "nested lazy 00")
  H.eq(a[1][1], 4, "nested lazy 11")
end

do
  local a = ffi.new("int[2]", setmetatable({1, 2}, {__len = function () return 2 end}))
  H.eq(a[0], 1, "raw table first")
  H.eq(a[1], 2, "raw table second")
end

print("ffi/366_init_lazy ok")
