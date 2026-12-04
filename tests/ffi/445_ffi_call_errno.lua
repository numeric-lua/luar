-- ffi/445_ffi_call_errno.lua -- errno survives stack/heap argument arrays.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_errno8 (int, int, int, int, int, int, int, int);
int helper_errno9 (int, int, int, int, int, int, int, int, int);
]]

do
  ffi.errno(0)
  H.eq(lib.helper_errno8(1234, 1, 2, 3, 4, 5, 6, 7), 28,
       "errno stack return")
  H.eq(ffi.errno(), 1234, "errno stack preserved")
end

do
  ffi.errno(0)
  H.eq(lib.helper_errno9(2345, 1, 2, 3, 4, 5, 6, 7, 8), 36,
       "errno heap return")
  H.eq(ffi.errno(), 2345, "errno heap preserved")
end

do
  ffi.errno(77)
  H.eq(ffi.errno(), 77, "errno set/read")
  ffi.errno(0)
  H.eq(ffi.errno(), 0, "errno reset")
end

do
  ffi.errno(0)
  lib.helper_errno8(0, 0, 0, 0, 0, 0, 0, 0)
  H.eq(ffi.errno(), 0, "errno zero preserved")
end

do
  ffi.errno(0)
  for i = 1, 100 do
    ffi.errno(0)
    H.eq(lib.helper_errno8(i, 0, 0, 0, 0, 0, 0, 0), 0,
         "errno repeat return " .. i)
    H.eq(ffi.errno(), i, "errno repeat " .. i)
  end
end

print("ffi/445_ffi_call_errno ok")
