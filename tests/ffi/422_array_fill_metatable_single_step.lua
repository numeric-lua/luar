-- ffi/422_array_fill_metatable_single_step.lua -- one-element __index
-- tables in the strided fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F422_Item;
]]

do
  local t = setmetatable({}, {__index = function (_, k) if k == 1 then return 9 end end})
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, t, 1, 1, 0, 2)
  H.eq(a[1], 9, "metatable scalar target")
  H.eq(a[0], 7, "metatable scalar start")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return ffi.new("int", 4) end
    end,
  })
  local a = ffi.new("int[3]", {7, 7, 7})
  ffi.array_fill(a, t, 1, 2, 0, 2)
  H.eq(a[2], 4, "metatable cdata scalar")
end

do
  local s = ffi.new("F422_Item", {x = 3, y = 4.5})
  local t = setmetatable({}, {__index = function (_, k) if k == 1 then return s end end})
  local a = ffi.new("F422_Item[3]")
  ffi.array_fill(a, t, 1, 1, 0, 2)
  H.eq(a[1].x, 3, "metatable aggregate x")
  H.eq(a[1].y, 4.5, "metatable aggregate y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {x = 6, y = 7.5} end
    end,
  })
  local a = ffi.new("F422_Item[3]")
  ffi.array_fill(a, t, 1, 2, 0, 2)
  H.eq(a[2].x, 6, "metatable table aggregate x")
  H.eq(a[2].y, 7.5, "metatable table aggregate y")
end

do
  local t = setmetatable({}, {__index = function () return nil end})
  local a = ffi.new("int[3]", {7, 7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 1, 0, 2) end,
           "cannot convert")
  H.eq(a[1], 7, "metatable nil atomic")
end

print("ffi/422_array_fill_metatable_single_step ok")
