-- diff-ffi/enums.lua -- enum constants, size and value round-trips.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
enum Color { RED, GREEN = 5, BLUE };
]]
print(n(ffi.sizeof("enum Color")))
local value = ffi.new("enum Color", 5)
print(n(value))
value = 6
print(n(value))
print(n(ffi.cast("int", value)))

local ok = pcall(function () return ffi.C.RED end)
print(ok and "constant" or "no-constant")
