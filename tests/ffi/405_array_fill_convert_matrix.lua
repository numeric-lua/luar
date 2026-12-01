-- ffi/405_array_fill_convert_matrix.lua -- contiguous and strided scalar
-- conversions must agree across the numeric type matrix.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x405)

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

local n = 6
for _, dt in ipairs(types) do
  for _, st in ipairs(types) do
    local dense = ffi.new(dt .. "[?]", n)
    local strided = ffi.new(dt .. "[?]", 2 * n)
    local src = ffi.new(st .. "[?]", n)
    local src2 = ffi.new(st .. "[?]", 2 * n)
    for i = 0, n - 1 do
      local v = value(st)
      src[i] = v
      src2[2 * i] = v
    end
    ffi.array_fill(dense, src, n)
    ffi.array_fill(strided, src2, n, 0, 0, 2, 2)
    for i = 0, n - 1 do
      H.eq(dense[i], strided[2 * i],
           "matrix " .. dt .. " <- " .. st .. " at " .. i)
    end
  end
end

print("ffi/405_array_fill_convert_matrix ok")
