-- ffi/408_array_fill_table_cdata_matrix.lua -- table-provided cdata scalars
-- must match direct cdata-array conversions across the type matrix.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x408)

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

local n = 5
for _, dt in ipairs(types) do
  for _, st in ipairs(types) do
    local src = ffi.new(st .. "[?]", n)
    local direct = ffi.new(dt .. "[?]", n)
    local via_table = ffi.new(dt .. "[?]", n)
    local t = {}
    for i = 0, n - 1 do
      src[i] = value(st)
      t[i + 1] = ffi.new(st, src[i])
    end
    ffi.array_fill(direct, src, n)
    ffi.array_fill(via_table, t, n)
    for i = 0, n - 1 do
      H.eq(via_table[i], direct[i],
           "table matrix " .. dt .. " <- " .. st .. " at " .. i)
    end
  end
end

print("ffi/408_array_fill_table_cdata_matrix ok")
