-- ffi/448_ffi_call_heap_recovery.lua -- repeated failed large calls must
-- leave no stack/GC residue before a successful retry.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

pcall(ffi.cdef, [[
struct FfiPairHeap { int a; int b; };
struct FfiPairHeap helper_pair16 (int, int, int, int, int, int, int, int,
                                  int, int, int, int, int, int, int, int);
]])

local args = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}

for i = 1, 100 do
  H.raises(function ()
    lib.helper_pair16(args[1], args[2], args[3], args[4],
                      args[5], args[6], args[7], args[8],
                      args[9], {}, args[11], args[12],
                      args[13], args[14], args[15], args[16])
  end, "cannot convert")
  local p = lib.helper_pair16(args[1], args[2], args[3], args[4],
                              args[5], args[6], args[7], args[8],
                              args[9], args[10], args[11], args[12],
                              args[13], args[14], args[15], args[16])
  H.eq(p.a, 17, "recovery a " .. i)
  H.eq(p.b, 119, "recovery b " .. i)
  if i % 10 == 0 then
    collectgarbage("collect")
  end
end

print("ffi/448_ffi_call_heap_recovery ok")
