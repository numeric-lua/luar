-- ffi/452_ffi_call_size_fuzz.lua -- randomized fixed calls across the
-- stack/heap argument-array boundary.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

math.randomseed(0x452)
local lib = S.helper()

ffi.cdef[[
int helper_zero (void);
int helper_sum8 (int, int, int, int, int, int, int, int);
int helper_sum9 (int, int, int, int, int, int, int, int, int);
int helper_sum16 (int, int, int, int, int, int, int, int,
                  int, int, int, int, int, int, int, int);
]]

do
  for _ = 1, 100 do
    local v = {}
    local sum = 0
    for i = 1, 8 do v[i] = math.random(-100, 100); sum = sum + v[i] end
    H.eq(lib.helper_sum8(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]),
         sum, "sum8 fuzz")
  end
end

do
  for _ = 1, 100 do
    local v = {}
    local sum = 0
    for i = 1, 9 do v[i] = math.random(-100, 100); sum = sum + v[i] end
    H.eq(lib.helper_sum9(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9]),
         sum, "sum9 fuzz")
  end
end

do
  for _ = 1, 100 do
    local v = {}
    local sum = 0
    for i = 1, 16 do v[i] = math.random(-100, 100); sum = sum + v[i] end
    H.eq(lib.helper_sum16(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8],
                          v[9], v[10], v[11], v[12], v[13], v[14], v[15],
                          v[16]), sum, "sum16 fuzz")
  end
end

do
  for _ = 1, 50 do H.eq(lib.helper_zero(), 42, "zero fuzz") end
end

do
  H.raises(function ()
    lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, {})
  end, "cannot convert")
  H.eq(lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, 9), 45,
       "size fuzz recovery")
end

print("ffi/452_ffi_call_size_fuzz ok")
