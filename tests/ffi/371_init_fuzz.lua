-- ffi/371_init_fuzz.lua -- deterministic randomized initializer checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int a; int b; int c; } F371_Item;
typedef union { int i; double d; } F371_Word;
]]

math.randomseed(0x371)

for _ = 1, 500 do
  local base = math.random(0, 1)
  local n = math.random(0, 6)
  local vals = {}
  for i = 0, n + 1 do vals[i] = math.random(-20, 20) end
  local t = setmetatable({}, {
    __index = function (_, k)
      if base == 0 and k >= 0 and k <= n - 1 then return vals[k] end
      if base == 1 and k >= 1 and k <= n then return vals[k - 1] end
    end,
  })
  local a = ffi.new("int[?]", n, t)
  for i = 0, n - 1 do H.eq(a[i], vals[i], "array init " .. i) end
end

for _ = 1, 500 do
  local base = math.random(0, 1)
  local vals = {}
  for i = 0, 2 do vals[i] = math.random(-20, 20) end
  local t = setmetatable({}, {
    __index = function (_, k)
      if base == 0 and k >= 0 and k <= 2 then return vals[k] end
      if base == 1 and k >= 1 and k <= 3 then return vals[k - 1] end
    end,
  })
  local s = ffi.new("F371_Item", t)
  H.eq(s.a, vals[0], "struct a")
  H.eq(s.b, vals[1], "struct b")
  H.eq(s.c, vals[2], "struct c")
end

for _ = 1, 200 do
  local base = math.random(0, 1)
  local v = math.random(-20, 20)
  local t = setmetatable({}, {
    __index = function (_, k)
      if base == 0 and k == 0 then return v end
      if base == 1 and k == 1 then return v end
    end,
  })
  local u = ffi.new("F371_Word", t)
  H.eq(u.i, v, "union init")
end

for _ = 1, 200 do
  local a = ffi.new("int[2][2]", setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return {1, 2} elseif k == 2 then return {3, 4} end
    end,
  }))
  H.eq(a[0][1], 2, "nested 01")
  H.eq(a[1][0], 3, "nested 10")
end

for _ = 1, 100 do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 0 then return 1 end end,
  })
  H.raises(function () ffi.new("int[0]", t) end, "initializer too long")
end

print("ffi/371_init_fuzz ok")
