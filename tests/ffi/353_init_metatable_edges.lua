-- ffi/353_init_metatable_edges.lua -- initializer lookup only takes the
-- generic path when __index is actually present.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F353_Item;
]]

do
  local t = setmetatable({1, 2}, {__len = function () return 2 end})
  local a = ffi.new("int[2]", t)
  H.eq(a[0], 1, "metatable without __index first")
  H.eq(a[1], 2, "metatable without __index second")
end

do
  local t = setmetatable({}, {__index = function (_, k) if k == 1 then return 9 end end})
  local a = ffi.new("int[1]", t)
  H.eq(a[0], 9, "metatable __index value")
end

do
  local t = setmetatable({}, {__index = function (_, k) if k == 1 then return false end end})
  local a = ffi.new("_Bool[1]", t)
  H.eq(a[0], false, "metatable __index false")
end

do
  local t = setmetatable({}, {__len = function () return 2 end})
  local s = ffi.new("F353_Item", t)
  H.eq(s.x, 0, "metatable missing field x")
  H.eq(s.y, 0, "metatable missing field y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {1, 2} elseif k == 2 then return {3, 4} end
    end,
  })
  local a = ffi.new("int[2][2]", t)
  H.eq(a[0][1], 2, "nested __index edge")
  H.eq(a[1][0], 3, "nested __index edge 2")
end

print("ffi/353_init_metatable_edges ok")
