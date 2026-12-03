-- diff-ffi/cdata.lua -- integer cdata arithmetic and casts.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

local a = ffi.new("int64_t", 100)
local b = ffi.new("int64_t", 58)
print(n(a + b))
print(n(a - b))
print(n(a * b))
print(n(ffi.cast("int64_t", -1) + 1))
print(n(ffi.new("uint64_t", 2) * 3))
print(n(ffi.new("int32_t", 7) * 6))

local p = ffi.new("int[4]", { 10, 20, 30, 40 })
print(n(p[0]) .. "," .. n(p[2]) .. "," .. n(p[3]))
local q = ffi.cast("int *", p)
q[1] = 21
print(n(p[1]))
print(n(ffi.sizeof(p)))
print(n(ffi.sizeof("int64_t")))
print(n(ffi.cast("uint8_t", 258)))
