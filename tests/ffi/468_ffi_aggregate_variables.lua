-- ffi/468_ffi_aggregate_variables.lua -- exported array/struct/pointer
-- variables are references into the library.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
struct FfiPairGlobal { int a; int b; };
extern int helper_array[3];
extern struct FfiPairGlobal helper_pair_global;
extern int *helper_ptr_global;
int helper_array_get (int);
void helper_array_set (int, int);
]]

do
  H.eq(lib.helper_array[0], 1, "array initial")
  H.eq(lib.helper_array[2], 3, "array last")
  lib.helper_array[1] = 9
  H.eq(lib.helper_array_get(1), 9, "array mutation visible to C")
end

do
  H.eq(lib.helper_pair_global.a, 4, "struct field a")
  H.eq(lib.helper_pair_global.b, 5, "struct field b")
  lib.helper_pair_global.a = 7
  H.eq(lib.helper_pair_global.a, 7, "struct field write")
end

do
  H.eq(lib.helper_ptr_global[0], 9, "pointer variable deref")
  lib.helper_ptr_global[0] = 11
  H.eq(lib.helper_array_get(1), 11, "pointer write visible")
end

do
  lib.helper_array_set(2, 12)
  H.eq(lib.helper_array[2], 12, "C write visible to Lua")
end

do
  for i = 1, 20 do
    lib.helper_array[0] = i
    H.eq(lib.helper_array_get(0), i, "array repeat " .. i)
  end
end

print("ffi/468_ffi_aggregate_variables ok")
