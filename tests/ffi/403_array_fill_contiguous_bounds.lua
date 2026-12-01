-- ffi/403_array_fill_contiguous_bounds.lua -- float-to-integer bounds in
-- contiguous cdata-array fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local src = ffi.new("double[5]", {1e300, -1e300, 0 / 0, 2.9, -2.9})
local dst = ffi.new("int64_t[5]")
ffi.array_fill(dst, src, 5)
H.eq(dst[0], 0, "contiguous positive overflow")
H.eq(dst[1], 0, "contiguous negative overflow")
H.eq(dst[2], 0, "contiguous NaN")
H.eq(dst[3], 2, "contiguous truncation positive")
H.eq(dst[4], -2, "contiguous truncation negative")

local u = ffi.new("uint64_t[3]")
local d = ffi.new("double[3]", {-1.0, 1e300, 3.5})
ffi.array_fill(u, d, 3)
H.eq(u[0], 0, "contiguous negative unsigned")
H.eq(u[1], 0, "contiguous unsigned overflow")
H.eq(u[2], 3, "contiguous unsigned truncation")

local i = ffi.new("int32_t[3]", {1, 2, 3})
local f = ffi.new("double[3]")
ffi.array_fill(f, i, 3)
H.eq(f[0], 1.0, "contiguous int to double first")
H.eq(f[2], 3.0, "contiguous int to double last")

local b = ffi.new("int[3]", {0, 1, 2})
local bo = ffi.new("_Bool[3]")
ffi.array_fill(bo, b, 3)
H.eq(bo[0], false, "contiguous bool zero")
H.eq(bo[1], true, "contiguous bool one")

print("ffi/403_array_fill_contiguous_bounds ok")
