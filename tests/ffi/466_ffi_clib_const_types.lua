-- ffi/466_ffi_clib_const_types.lua -- exported constants of several types.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
extern const unsigned int helper_const_u;
extern const long helper_const_l;
extern const double helper_const_f;
int abs(int);
]]

do
  H.eq(lib.helper_const_u, 4000000000, "unsigned constant")
end

do
  H.eq(tonumber(lib.helper_const_l), -5, "long constant")
end

do
  H.eq(lib.helper_const_f, 1.5, "double constant")
end

do
  H.eq(lib.abs(-3), 3, "function evicts constants")
  H.eq(lib.helper_const_u, 4000000000, "unsigned after function")
  H.eq(lib.helper_const_f, 1.5, "double after function")
end

do
  for i = 1, 20 do
    H.eq(tonumber(lib.helper_const_l), -5, "long repeat " .. i)
    H.eq(lib.helper_const_f, 1.5, "double repeat " .. i)
  end
end

print("ffi/466_ffi_clib_const_types ok")
