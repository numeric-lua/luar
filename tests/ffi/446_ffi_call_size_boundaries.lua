-- ffi/446_ffi_call_size_boundaries.lua -- zero, small and large fixed calls.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_zero (void);
int helper_sum8 (int, int, int, int, int, int, int, int);
int helper_sum9 (int, int, int, int, int, int, int, int, int);
int helper_sum16 (int, int, int, int, int, int, int, int,
                  int, int, int, int, int, int, int, int);
]]

do
  H.eq(lib.helper_zero(), 42, "zero arguments")
end

do
  H.eq(lib.helper_sum8(1, 2, 3, 4, 5, 6, 7, 8), 36, "eight arguments")
end

do
  H.eq(lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, 9), 45, "nine arguments")
end

do
  H.eq(lib.helper_sum16(1, 2, 3, 4, 5, 6, 7, 8,
                        9, 10, 11, 12, 13, 14, 15, 16),
       136, "sixteen arguments")
end

do
  for i = 1, 100 do
    H.eq(lib.helper_sum16(0, 0, 0, 0, i, 0, 0, 0,
                          0, 0, 0, 0, 0, 0, 0, 0), i,
         "sixteen repeat " .. i)
  end
end

print("ffi/446_ffi_call_size_boundaries ok")
