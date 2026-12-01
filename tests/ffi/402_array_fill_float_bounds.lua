-- ffi/402_array_fill_float_bounds.lua -- out-of-range float to integer
-- conversions in strided scalar fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local src = ffi.new("double[10]")
src[0] = 1e300
src[2] = -1e300
src[4] = 0 / 0
src[6] = 2.9
src[8] = -2.9
local dst = ffi.new("int64_t[5]")
ffi.array_fill(dst, src, 5, 0, 0, 1, 2)
H.eq(dst[0], 0, "positive overflow")
H.eq(dst[1], 0, "negative overflow")
H.eq(dst[2], 0, "NaN")
H.eq(dst[3], 2, "positive truncation")
H.eq(dst[4], -2, "negative truncation")

local u = ffi.new("uint64_t[3]")
local d = ffi.new("double[6]")
d[0] = -1.0
d[2] = 1e300
d[4] = 3.5
ffi.array_fill(u, d, 3, 0, 0, 1, 2)
H.eq(u[0], 0, "negative to unsigned")
H.eq(u[1], 0, "unsigned overflow")
H.eq(u[2], 3, "unsigned truncation")

print("ffi/402_array_fill_float_bounds ok")
