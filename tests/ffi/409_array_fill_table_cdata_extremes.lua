-- ffi/409_array_fill_table_cdata_extremes.lua -- extreme cdata scalar values
-- in table fills must match direct cdata sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local types = {
  "int8_t", "uint8_t", "int16_t", "uint16_t",
  "int32_t", "uint32_t", "int64_t", "uint64_t",
  "float", "double", "_Bool",
}

local values = {
  ffi.cast("int64_t", 0x7fffffffffffffff),
  ffi.cast("int64_t", -9223372036854775807 - 1),
  ffi.cast("int64_t", -1),
  ffi.cast("int64_t", 255),
}

local function same (a, b)
  if a ~= a and b ~= b then return true end
  return a == b
end

for _, dt in ipairs(types) do
  for _, st in ipairs(types) do
    local src = ffi.new(st .. "[?]", #values)
    local direct = ffi.new(dt .. "[?]", #values)
    local via_table = ffi.new(dt .. "[?]", #values)
    local t = {}
    for i = 1, #values do
      src[i - 1] = ffi.cast(st, values[i])
      t[i] = ffi.new(st, src[i - 1])
    end
    ffi.array_fill(direct, src, #values)
    ffi.array_fill(via_table, t, #values)
    for i = 0, #values - 1 do
      H.check(same(via_table[i], direct[i]),
              "extreme table " .. dt .. " <- " .. st .. " at " .. i)
    end
  end
end

print("ffi/409_array_fill_table_cdata_extremes ok")
