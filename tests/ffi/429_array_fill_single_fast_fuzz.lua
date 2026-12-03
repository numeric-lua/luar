-- ffi/429_array_fill_single_fast_fuzz.lua -- randomized one-element fast
-- paths must match contiguous fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F429_Item;
]]

math.randomseed(0x429)

local types = {
  "int8_t", "uint8_t", "int16_t", "uint16_t",
  "int32_t", "uint32_t", "int64_t", "uint64_t",
  "float", "double", "_Bool",
}

local function value (t)
  if t == "_Bool" then return math.random(0, 1) == 1 end
  if t == "float" or t == "double" then
    return (math.random() - 0.5) * 1e6
  end
  return math.random(-100000, 100000)
end

local function same (a, b)
  if a ~= a and b ~= b then return true end
  return a == b
end

for _ = 1, 600 do
  local dt = types[math.random(#types)]
  local st = types[math.random(#types)]
  local src = ffi.new(st, value(st))
  local n = math.random(1, 6)
  local off = math.random(0, n - 1)
  local step = math.random(1, 3)
  local dense = ffi.new(dt .. "[1]")
  local strided = ffi.new(dt .. "[?]", n)
  ffi.array_fill(dense, src, 1)
  ffi.array_fill(strided, src, 1, off, 0, step)
  H.check(same(dense[0], strided[off]), "fast scalar fuzz")
end

for _ = 1, 300 do
  local dt = types[math.random(#types)]
  local st = types[math.random(#types)]
  local src = ffi.new(st .. "[2]")
  src[1] = value(st)
  local n = math.random(1, 6)
  local off = math.random(0, n - 1)
  local step = -math.random(1, 2)
  local dense = ffi.new(dt .. "[1]")
  local strided = ffi.new(dt .. "[?]", n)
  ffi.array_fill(dense, src, 1, 0, 1)
  ffi.array_fill(strided, src, 1, off, 1, step)
  H.check(same(dense[0], strided[off]), "fast array reverse fuzz")
end

for _ = 1, 300 do
  local dt = types[math.random(#types)]
  local t = {ffi.new(dt, value(dt))}
  local n = math.random(1, 6)
  local off = math.random(0, n - 1)
  local dense = ffi.new(dt .. "[1]")
  local strided = ffi.new(dt .. "[?]", n)
  ffi.array_fill(dense, t, 1)
  ffi.array_fill(strided, t, 1, off, 0, 2)
  H.check(same(dense[0], strided[off]), "fast table fuzz")
end

for _ = 1, 200 do
  local s = ffi.new("F429_Item", {x = math.random(-9, 9), y = math.random()})
  local n = math.random(1, 6)
  local off = math.random(0, n - 1)
  local dense = ffi.new("F429_Item[1]")
  local strided = ffi.new("F429_Item[?]", n)
  ffi.array_fill(dense, s, 1)
  ffi.array_fill(strided, s, 1, off, 0, 2)
  H.eq(dense[0].x, strided[off].x, "fast aggregate x")
  H.eq(dense[0].y, strided[off].y, "fast aggregate y")
end

for _ = 1, 200 do
  local v = math.random(-9, 9)
  local t = setmetatable({}, {
    __index = function (_, k) if k == 1 then return v end end,
  })
  local n = math.random(1, 6)
  local off = math.random(0, n - 1)
  local dense = ffi.new("int[1]")
  local strided = ffi.new("int[?]", n)
  ffi.array_fill(dense, t, 1)
  ffi.array_fill(strided, t, 1, off, 0, 2)
  H.eq(dense[0], strided[off], "fast metatable fuzz")
end

print("ffi/429_array_fill_single_fast_fuzz ok")
