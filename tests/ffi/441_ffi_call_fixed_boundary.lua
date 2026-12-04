-- ffi/441_ffi_call_fixed_boundary.lua -- fixed-arity calls at the stack
-- argument-array boundary.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_sum8 (int, int, int, int, int, int, int, int);
int helper_sum9 (int, int, int, int, int, int, int, int, int);
double helper_sum8d (double, double, double, double,
                     double, double, double, double);
]]

do
  H.eq(lib.helper_sum8(1, 2, 3, 4, 5, 6, 7, 8), 36, "eight fixed ints")
end

do
  H.eq(lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, 9), 45, "nine fixed ints")
end

do
  H.eq(lib.helper_sum8d(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0),
       36.0, "eight fixed doubles")
end

do
  local t = {1, 2, 3, 4, 5, 6, 7, 8}
  H.eq(lib.helper_sum8(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8]),
       36, "eight table values")
end

do
  local vals = ffi.new("int[8]", {1, 2, 3, 4, 5, 6, 7, 8})
  H.eq(lib.helper_sum8(vals[0], vals[1], vals[2], vals[3],
                       vals[4], vals[5], vals[6], vals[7]),
       36, "eight cdata values")
end

print("ffi/441_ffi_call_fixed_boundary ok")
