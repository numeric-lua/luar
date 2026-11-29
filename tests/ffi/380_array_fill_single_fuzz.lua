-- ffi/380_array_fill_single_fuzz.lua -- deterministic one-element fill checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F380_Item;
]]

math.randomseed(0x380)

for _ = 1, 500 do
  local n = math.random(1, 6)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local off = math.random(0, n - 1)
  local v = math.random(-20, 20)
  ffi.array_fill(a, {v}, 1, off)
  for i = 0, n - 1 do
    H.eq(a[i], i == off and v or -1, "single scalar " .. i)
  end
end

for _ = 1, 300 do
  local n = math.random(1, 5)
  local a = ffi.new("F380_Item[?]", n)
  local s = ffi.new("F380_Item", {x = math.random(-9, 9), y = math.random()})
  local off = math.random(0, n - 1)
  ffi.array_fill(a, {s}, 1, off)
  for i = 0, n - 1 do
    if i == off then
      H.eq(a[i].x, s.x, "single struct x " .. i)
      H.eq(a[i].y, s.y, "single struct y " .. i)
    else
      H.eq(a[i].x, 0, "single struct tail " .. i)
    end
  end
end

for _ = 1, 200 do
  local n = math.random(1, 4)
  local a = ffi.new("int *[?]", n)
  local p = ffi.cast("int *", math.random(1, 1000))
  local off = math.random(0, n - 1)
  ffi.array_fill(a, {p}, 1, off)
  for i = 0, n - 1 do
    if i == off then H.eq(a[i], p, "single pointer " .. i)
    else H.eq(a[i], nil, "single pointer tail " .. i) end
  end
end

for _ = 1, 100 do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 1 then return 7 end end,
  })
  local a = ffi.new("int[1]")
  ffi.array_fill(a, t, 1)
  H.eq(a[0], 7, "metatable single")
end

for _ = 1, 100 do
  local a = ffi.new("int[1]", {5})
  H.raises(function () ffi.array_fill(a, {"bad"}, 1) end,
           "cannot convert string")
  H.eq(a[0], 5, "single error atomic")
end

print("ffi/380_array_fill_single_fuzz ok")
