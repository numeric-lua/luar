-- ffi/464_ffi_c_constant.lua -- exported integer constants through ffi.C.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
extern const int helper_const_value;
int abs(int);
]]

do
  H.eq(lib.helper_const_value, 77, "constant via loaded namespace")
end

do
  H.eq(lib.helper_const_value, 77, "constant via ffi.C")
end

do
  for i = 1, 20 do
    H.eq(lib.helper_const_value, 77, "constant repeat " .. i)
  end
end

do
  H.eq(ffi.C.abs(-3), 3, "function after constant")
  H.eq(lib.helper_const_value, 77, "constant after function")
end

do
  local copy = lib.helper_const_value
  H.eq(copy, 77, "constant value copy")
  H.eq(lib.helper_const_value, copy, "constant stable")
end

print("ffi/464_ffi_c_constant ok")
