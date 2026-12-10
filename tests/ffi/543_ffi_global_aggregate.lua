-- ffi/543_ffi_global_aggregate.lua -- aggregate data symbols via global load.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

ffi.cdef[[
struct FfiPairGlobal543 { int a; int b; };
extern int helper_array[3];
extern struct FfiPairGlobal543 helper_pair_global;
extern int *helper_ptr_global;
int helper_array_get (int);
void helper_array_set (int, int);
]]

ffi.C.helper_array_set(0, 1)
ffi.C.helper_array_set(1, 2)
ffi.C.helper_array_set(2, 3)
ffi.C.helper_pair_global.a = 4
ffi.C.helper_pair_global.b = 5

do H.eq(ffi.C.helper_array[0], 1, "global array first") end
do H.eq(ffi.C.helper_pair_global.a, 4, "global struct a") end
do H.eq(ffi.C.helper_ptr_global[0], 2, "global pointer") end

do
  ffi.C.helper_pair_global.b = 55
  H.eq(lib.helper_pair_global.b, 55, "global struct write")
end

do
  ffi.C.helper_array_set(0, 77)
  H.eq(ffi.C.helper_array_get(0), 77, "global array write")
end

print("ffi/543_ffi_global_aggregate ok")
