-- tests/ffi/407_enum_signedness.lua -- signed and unsigned enum storage.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/407_enum_signedness: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local helper = S.helper()

ffi.cdef[[
enum Neg { NEG = -1, ZERO = 0, POS = 5 };
enum Big { BIG = 2147483648 };
enum Max { MAXV = 4294967295 };
enum HelperNeg { HELPER_NEG = -1, HELPER_POS = 7 };
enum HelperNeg helper_neg_enum (enum HelperNeg e);
]]

H.eq(tonumber(ffi.new("enum Neg", -1)), -1)
H.eq(tonumber(ffi.cast("enum Neg", 4294967295)), -1)
H.eq(tonumber(ffi.cast("int", ffi.new("enum Neg", -1))), -1)
H.eq(tonumber(ffi.new("enum Big", 2147483648)), 2147483648)
H.eq(tonumber(ffi.new("enum Max", 4294967295)), 4294967295)
H.eq(ffi.sizeof("enum Neg"), 4)
H.eq(ffi.C.NEG, -1)
H.eq(ffi.C.BIG, 2147483648)

H.eq(tonumber(helper.helper_neg_enum(ffi.new("enum HelperNeg", 5))), 3)
H.eq(tonumber(helper.helper_neg_enum(ffi.new("enum HelperNeg", -1))), -3)

local array = ffi.new("enum Neg[3]")
array[0] = -1
array[1] = 0
array[2] = 5
H.eq(tonumber(array[0]), -1)
H.eq(tonumber(array[1]), 0)
H.eq(tonumber(array[2]), 5)

-- The J4 enum array read only traces unsigned enums; signed ones must fall
-- back to the interpreter with the same values.
if jit and jit.status() ~= false then
  jit.opt.start("ir=1")
  local sum = 0
  for _ = 1, 50 do
    for index = 0, 2 do
      sum = sum + tonumber(array[index])
    end
  end
  H.eq(sum, 50 * 4)
end

H.raises(function () return ffi.new("enum Neg", "x") end, "convert")

print("ffi/407_enum_signedness ok")
