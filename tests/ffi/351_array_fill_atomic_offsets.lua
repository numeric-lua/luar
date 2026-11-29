-- ffi/351_array_fill_atomic_offsets.lua -- atomic table fills with offsets
-- and metamethod-provided values.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; int y; } F351_Item;
]]

do
  local a = ffi.new("int[6]", {9, 9, 9, 9, 9, 9})
  H.raises(function () ffi.array_fill(a, {1, 2, "bad"}, 3, 2) end,
           "cannot convert string")
  for i = 0, 5 do H.eq(a[i], 9, "scalar offset atomic " .. i) end
end

do
  local a = ffi.new("F351_Item[3]", {{x = 7, y = 8}, {x = 7, y = 8}})
  H.raises(function ()
    ffi.array_fill(a, {{x = 1, y = 2}, {x = "bad", y = 4}}, 2, 1)
  end, "cannot convert string")
  H.eq(a[0].x, 7, "struct offset atomic start")
  H.eq(a[1].x, 7, "struct offset atomic first")
  H.eq(a[1].y, 8, "struct offset atomic second")
end

do
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  H.raises(function () ffi.array_fill(a, {"x", "bad"}, 1, 2, 1) end,
           "cannot convert string")
  H.eq(a[3], 9, "source offset atomic tail")
  H.eq(a[2], 9, "source offset atomic target")
end

do
  local base = setmetatable({}, {
    __len = function () return 4 end,
    __index = function (_, k) return k + 10 end,
  })
  local a = ffi.new("int[4]")
  ffi.array_fill(a, base, 2, 1, 1)
  H.eq(a[0], 0, "metatable offset start")
  H.eq(a[1], 12, "metatable offset first")
  H.eq(a[2], 13, "metatable offset second")
  H.eq(a[3], 0, "metatable offset tail")
end

do
  local base = setmetatable({1, 2}, {__len = function () return 2 end})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, base)
  H.eq(a[0], 1, "metatable without __index first")
  H.eq(a[1], 2, "metatable without __index second")
end

do
  local base = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k) if k == 1 then return 4 end return nil end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, base, 2) end, "cannot convert nil")
  H.eq(a[0], 9, "metatable nil atomic first")
  H.eq(a[1], 9, "metatable nil atomic second")
end

do
  local base = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k) if k == 2 then error("boom") end return k end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, base, 2) end, "boom")
  H.eq(a[0], 9, "metatable error atomic first")
  H.eq(a[1], 9, "metatable error atomic second")
end

do
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, {1}, 2) end, "exceeds table")
  H.eq(a[0], 9, "short source first")
  H.eq(a[1], 9, "short source second")
end

print("ffi/351_array_fill_atomic_offsets ok")
