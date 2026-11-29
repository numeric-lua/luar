-- ffi/368_struct_base0_single.lua -- struct key 0 detection is cached.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F368_Item;
typedef struct { struct { int a; int b; }; int c; } F368_Nested;
typedef union { int i; double d; } F368_Word;
]]

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 0 and k <= 1 then return k end
    end,
  })
  local s = ffi.new("F368_Item", t)
  H.eq(s.x, 0, "struct base0 x")
  H.eq(s.y, 1, "struct base0 y")
  H.eq(n, 2, "struct key0 not doubled")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 1 and k <= 2 then return k * 2 end
    end,
  })
  local s = ffi.new("F368_Item", t)
  H.eq(s.x, 2, "struct base1 x")
  H.eq(s.y, 4, "struct base1 y")
  H.eq(n, 3, "struct base1 lookups")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 0 and k <= 2 then return k + 1 end
    end,
  })
  local s = ffi.new("F368_Nested", t)
  H.eq(s.a, 1, "nested base0 a")
  H.eq(s.b, 2, "nested base0 b")
  H.eq(s.c, 3, "nested base0 c")
  H.eq(n, 3, "nested base0 lookups")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k == 0 then return 7 end
    end,
  })
  local u = ffi.new("F368_Word", t)
  H.eq(u.i, 7, "union base0")
  H.eq(n, 1, "union key0 once")
end

do
  local s = ffi.new("F368_Item", {3, 4})
  H.eq(s.x, 3, "raw struct x")
  H.eq(s.y, 4, "raw struct y")
end

print("ffi/368_struct_base0_single ok")
