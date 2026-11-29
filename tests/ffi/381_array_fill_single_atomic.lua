-- ffi/381_array_fill_single_atomic.lua -- one-element conversions fail
-- atomically across aggregate and pointer destinations.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F381_Item;
]]

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {x = 1, y = "bad"} end
    end,
  })
  local a = ffi.new("F381_Item[1]", {{x = 9, y = 9}})
  H.raises(function () ffi.array_fill(a, t, 1) end, "cannot convert")
  H.eq(a[0].x, 9, "aggregate field atomic x")
  H.eq(a[0].y, 9, "aggregate field atomic y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {1, 2, 3, 4, 5} end
    end,
  })
  local a = ffi.new("int[2][2]", {{7, 8}})
  H.raises(function () ffi.array_fill(a, t, 1) end, "initializer too long")
  H.eq(a[0][0], 7, "array aggregate atomic first")
  H.eq(a[0][1], 8, "array aggregate atomic second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return "bad" end
    end,
  })
  local p = ffi.cast("int *", 3)
  local a = ffi.new("int *[1]")
  a[0] = p
  H.raises(function () ffi.array_fill(a, t, 1) end, "cannot convert")
  H.eq(a[0], p, "pointer atomic")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return false end
    end,
  })
  local a = ffi.new("_Bool[1]", {true})
  ffi.array_fill(a, t, 1)
  H.eq(a[0], false, "bool metatable scalar")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1.5 end
    end,
  })
  local a = ffi.new("double[1]")
  ffi.array_fill(a, t, 1)
  H.eq(a[0], 1.5, "double metatable scalar")
end

print("ffi/381_array_fill_single_atomic ok")
