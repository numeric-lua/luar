-- ffi/447_ffi_call_struct_heap.lua -- heap argument arrays with aggregate
-- returns, including an error followed by a successful call.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
struct FfiPairHeap { int a; int b; };
struct FfiPairHeap helper_pair9 (int, int, int, int, int, int, int, int, int);
struct FfiPairHeap helper_pair16 (int, int, int, int, int, int, int, int,
                           int, int, int, int, int, int, int, int);
]]

do
  local p = lib.helper_pair9(1, 2, 3, 4, 5, 6, 7, 8, 9)
  H.eq(p.a, 10, "pair9 a")
  H.eq(p.b, 35, "pair9 b")
end

do
  local p = lib.helper_pair16(1, 2, 3, 4, 5, 6, 7, 8,
                              9, 10, 11, 12, 13, 14, 15, 16)
  H.eq(p.a, 17, "pair16 a")
  H.eq(p.b, 119, "pair16 b")
end

do
  for i = 1, 50 do
    local p = lib.helper_pair16(i, 1, 1, 1, 1, 1, 1, 1,
                                1, 1, 1, 1, 1, 1, 1, 0)
    H.eq(p.a, i, "pair16 repeat a " .. i)
    H.eq(p.b, 14, "pair16 repeat b " .. i)
  end
end

do
  H.raises(function ()
    lib.helper_pair16(1, 2, 3, 4, 5, 6, 7, 8,
                      9, {}, 11, 12, 13, 14, 15, 16)
  end, "cannot convert")
  local p = lib.helper_pair16(1, 2, 3, 4, 5, 6, 7, 8,
                              9, 10, 11, 12, 13, 14, 15, 16)
  H.eq(p.a, 17, "pair16 recovery a")
  H.eq(p.b, 119, "pair16 recovery b")
end

print("ffi/447_ffi_call_struct_heap ok")
