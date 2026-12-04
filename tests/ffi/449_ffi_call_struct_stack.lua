-- ffi/449_ffi_call_struct_stack.lua -- eight-argument struct return on the
-- stack argument-array path.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
struct FfiPairHeap8 { int a; int b; };
struct FfiPairHeap8 helper_pair8 (int, int, int, int, int, int, int, int);
]]

do
  local p = lib.helper_pair8(1, 2, 3, 4, 5, 6, 7, 8)
  H.eq(p.a, 9, "pair8 a")
  H.eq(p.b, 27, "pair8 b")
end

do
  for i = 1, 100 do
    local p = lib.helper_pair8(i, 1, 1, 1, 1, 1, 1, 0)
    H.eq(p.a, i, "pair8 repeat a " .. i)
    H.eq(p.b, 6, "pair8 repeat b " .. i)
  end
end

do
  H.raises(function ()
    lib.helper_pair8(1, 2, 3, 4, 5, 6, 7, {})
  end, "cannot convert")
  local p = lib.helper_pair8(1, 2, 3, 4, 5, 6, 7, 8)
  H.eq(p.a, 9, "pair8 recovery a")
  H.eq(p.b, 27, "pair8 recovery b")
end

print("ffi/449_ffi_call_struct_stack ok")
