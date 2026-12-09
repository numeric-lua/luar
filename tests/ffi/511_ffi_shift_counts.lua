-- ffi/511_ffi_shift_counts.lua -- shift counts are masked to 63.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local one = ffi.cast("uint64_t", 1)

do H.eq(tostring(one << 64), "1ULL", "left 64") end
do H.eq(tostring(one >> 64), "1ULL", "right 64") end
do H.eq(tostring(one << -1), "9223372036854775808ULL", "left -1") end
do H.eq(tostring(one >> -1), "0ULL", "right -1") end

do
  local m = ffi.cast("int64_t", -1)
  H.eq(tostring(m >> 1), "9223372036854775807LL", "signed arithmetic shift")
end

print("ffi/511_ffi_shift_counts ok")
