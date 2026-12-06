-- ffi/499_ffi_float_edges.lua -- NaN, infinity, signed zero and narrowing.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local nan = tonumber(ffi.new("double", 0 / 0))
  H.eq(nan ~= nan, true, "NaN not equal to itself")
end

do
  local inf = tonumber(ffi.new("double", math.huge))
  H.eq(inf > 1e308, true, "positive infinity")
  H.eq(-inf < -1e308, true, "negative infinity")
end

do
  local z = ffi.new("double", -0.0)
  H.eq(z == 0.0, true, "negative zero equals zero")
  H.eq(1 / tonumber(z), -math.huge, "negative zero reciprocal")
end

do
  local f = ffi.new("float", 1 / 3)
  H.check(math.abs(tonumber(f) - 1 / 3) < 1e-7, "float precision")
  H.check(tonumber(f) ~= 1 / 3, "float narrowing visible")
end

do
  local f = ffi.cast("float", 1e40)
  H.eq(tonumber(f) == math.huge, true, "float overflow to inf")
end

print("ffi/499_ffi_float_edges ok")
