-- ffi/467_ffi_variables.lua -- exported variables are snapshots per access.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
extern int helper_var_value;
extern int helper_var_other;
extern const int helper_const_a;
void helper_set_vars (int, int);
]]

do
  H.eq(lib.helper_var_value, 1, "variable initial")
  H.eq(lib.helper_var_other, 2, "second variable initial")
end

do
  lib.helper_set_vars(7, 8)
  H.eq(lib.helper_var_value, 7, "variable after set")
  H.eq(lib.helper_var_other, 8, "second variable after set")
end

do
  lib.helper_var_value = 9
  H.eq(lib.helper_var_value, 9, "variable assigned from Lua")
  lib.helper_var_other = 10
  H.eq(lib.helper_var_other, 10, "second variable assigned")
end

do
  H.eq(lib.helper_const_a, 11, "constant after variable writes")
  lib.helper_set_vars(11, 12)
  H.eq(lib.helper_const_a, 11, "constant unaffected")
end

do
  for i = 1, 20 do
    lib.helper_set_vars(i, i + 1)
    H.eq(lib.helper_var_value, i, "variable repeat " .. i)
    H.eq(lib.helper_var_other, i + 1, "second variable repeat " .. i)
  end
end

print("ffi/467_ffi_variables ok")
