-- ffi/426_array_fill_scalar_single_matrix.lua -- one-element scalar cdata
-- sources must match between contiguous and strided fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x426)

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

for _, dt in ipairs(types) do
  for _, st in ipairs(types) do
    local v = value(st)
    local src = ffi.new(st, v)
    local dense = ffi.new(dt .. "[1]")
    local strided = ffi.new(dt .. "[3]")
    ffi.array_fill(dense, src, 1)
    ffi.array_fill(strided, src, 1, 1, 0, 2)
    H.check(same(dense[0], strided[1]),
            "scalar matrix " .. dt .. " <- " .. st)
  end
end

print("ffi/426_array_fill_scalar_single_matrix ok")
