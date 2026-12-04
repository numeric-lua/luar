-- ffi/455_ffi_call_errno16.lua -- errno survives the large heap call path.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_errno16 (int, int, int, int, int, int, int, int,
                    int, int, int, int, int, int, int, int, int);
]]

do
  ffi.errno(0)
  H.eq(lib.helper_errno16(3456, 1, 2, 3, 4, 5, 6, 7, 8,
                          9, 10, 11, 12, 13, 14, 15, 16), 136,
       "errno16 return")
  H.eq(ffi.errno(), 3456, "errno16 preserved")
end

do
  ffi.errno(0)
  H.eq(lib.helper_errno16(0, 0, 0, 0, 0, 0, 0, 0,
                          0, 0, 0, 0, 0, 0, 0, 0, 0), 0,
       "errno16 zero return")
  H.eq(ffi.errno(), 0, "errno16 zero preserved")
end

do
  ffi.errno(0)
  local ok = pcall(function ()
    lib.helper_errno16(1, 2, 3, 4, 5, 6, 7, 8, 9,
                       10, 11, 12, 13, 14, 15, 16, {})
  end)
  H.eq(ok, false, "errno16 invalid call")
  H.eq(ffi.errno(), 0, "errno16 invalid leaves errno")
end

do
  for i = 1, 50 do
    ffi.errno(0)
    lib.helper_errno16(i, 0, 0, 0, 0, 0, 0, 0,
                       0, 0, 0, 0, 0, 0, 0, 0, 0)
    H.eq(ffi.errno(), i, "errno16 repeat " .. i)
  end
end

print("ffi/455_ffi_call_errno16 ok")
