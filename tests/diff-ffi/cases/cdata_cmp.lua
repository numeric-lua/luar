-- diff-ffi/cdata_cmp.lua -- integer cdata comparisons and casts.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

local one = ffi.new("int64_t", 1)
local two = ffi.new("int64_t", 2)
print(b(one < two))
print(b(one == ffi.new("int64_t", 1)))
print(b(one ~= two))
print(b(ffi.cast("uint64_t", one) == ffi.new("uint64_t", 1)))
local negative = ffi.new("int32_t", -1)
print(b(negative < 0))
print(b(ffi.cast("uint32_t", negative) > 0))
local pointer_a = ffi.new("int[2]")
local pointer_b = pointer_a + 1
print(b(pointer_b > pointer_a))
print(b(pointer_a == pointer_b - 1))
print(n(ffi.cast("intptr_t", pointer_b) - ffi.cast("intptr_t", pointer_a)))
