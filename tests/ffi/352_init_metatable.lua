-- ffi/352_init_metatable.lua -- ffi.new initializers read through __index.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F352_Item;
]]

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 10 elseif k == 2 then return 20 end
    end,
  })
  local a = ffi.new("int[2]", t)
  H.eq(a[0], 10, "array __index first")
  H.eq(a[1], 20, "array __index second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 3 elseif k == 2 then return 4 end
    end,
  })
  local s = ffi.new("F352_Item", t)
  H.eq(s.x, 3, "struct positional __index x")
  H.eq(s.y, 4, "struct positional __index y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == "x" then return 7 elseif k == "y" then return 8 end
    end,
  })
  local s = ffi.new("F352_Item", t)
  H.eq(s.x, 7, "struct named __index x")
  H.eq(s.y, 8, "struct named __index y")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {1, 2} elseif k == 2 then return {3, 4} end
    end,
  })
  local a = ffi.new("int[2][2]", t)
  H.eq(a[0][0], 1, "nested __index 00")
  H.eq(a[1][1], 4, "nested __index 11")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 0 then return 5 end end,
  })
  local a = ffi.new("int[2]", t)
  H.eq(a[0], 5, "zero-based __index detection")
  H.eq(a[1], 5, "zero-based broadcast")
end

print("ffi/352_init_metatable ok")
