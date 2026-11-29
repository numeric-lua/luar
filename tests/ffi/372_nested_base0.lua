-- ffi/372_nested_base0.lua -- cached key 0 reaches anonymous nested fields.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { struct { int a; }; int b; } F372_One;
typedef struct { struct { struct { int a; }; int b; }; int c; } F372_Two;
typedef union { struct { int i; int j; }; double d; } F372_Word;
]]

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k == 0 then return 10 elseif k == 1 then return 20 end
    end,
  })
  local s = ffi.new("F372_One", t)
  H.eq(s.a, 10, "nested one a")
  H.eq(s.b, 20, "nested one b")
  H.eq(n, 2, "nested one key0 once")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k == 0 then return 1 elseif k == 1 then return 2 elseif k == 2 then return 3 end
    end,
  })
  local s = ffi.new("F372_Two", t)
  H.eq(s.a, 1, "nested two a")
  H.eq(s.b, 2, "nested two b")
  H.eq(s.c, 3, "nested two c")
  H.eq(n, 3, "nested two key0 once")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == "a" then return 7 elseif k == "b" then return 8 end
    end,
  })
  local s = ffi.new("F372_One", t)
  H.eq(s.a, 7, "nested named a")
  H.eq(s.b, 8, "nested named b")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k == 0 then return 4 elseif k == 1 then return 5 end
    end,
  })
  local u = ffi.new("F372_Word", t)
  H.eq(u.i, 4, "nested union i")
  H.eq(u.j, 5, "nested union j")
  H.eq(n, 2, "nested union key0 once")
end

do
  local s = ffi.new("F372_One", {11, 12})
  H.eq(s.a, 11, "raw nested a")
  H.eq(s.b, 12, "raw nested b")
end

print("ffi/372_nested_base0 ok")
