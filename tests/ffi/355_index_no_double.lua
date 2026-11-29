-- ffi/355_index_no_double.lua -- each missing lookup calls __index once.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F355_Item;
]]

local function counter (limit)
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 1 and k <= limit then return k * 2 end
    end,
  })
  return t, function () return n end
end

do
  local t, calls = counter(3)
  local a = ffi.new("int[3]", t)
  H.eq(a[0], 2, "array value first")
  H.eq(a[2], 6, "array value last")
  -- key 0 for base detection, keys 1..3, and key 4 to stop.
  H.eq(calls(), 5, "array lookups not doubled")
end

do
  local t, calls = counter(2)
  local s = ffi.new("F355_Item", t)
  H.eq(s.x, 2, "struct x")
  H.eq(s.y, 4, "struct y")
  -- key 0 for base detection plus keys 1 and 2.
  H.eq(calls(), 3, "struct lookups not doubled")
end

do
  local t, calls = counter(2)
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[0], 2, "fill value first")
  H.eq(a[1], 4, "fill value last")
  H.eq(calls(), 2, "fill lookups not doubled")
end

do
  local t, calls = counter(3)
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2, 0, 1)
  H.eq(a[0], 4, "fill offset first")
  H.eq(a[1], 6, "fill offset second")
  H.eq(calls(), 2, "fill offset lookups")
end

do
  local t = setmetatable({1, 2}, {__len = function () return 2 end})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t)
  H.eq(a[0], 1, "plain fast path first")
  H.eq(a[1], 2, "plain fast path second")
end

print("ffi/355_index_no_double ok")
