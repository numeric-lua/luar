-- diff-ffi/arrays.lua -- nested arrays and struct arrays.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct point { int x; int y; };
]]
local grid = ffi.new("int[3][2]", { { 1, 2 }, { 3, 4 }, { 5, 6 } })
print(n(grid[0][0]) .. n(grid[0][1]) .. n(grid[1][0]) .. n(grid[1][1]))
grid[2][1] = 60
print(n(grid[2][1]))
print(n(ffi.sizeof(grid)))
print(n(ffi.sizeof(grid[0])))

local points = ffi.new("struct point[2]")
points[0].x = 1
points[0].y = 2
points[1].x = 3
points[1].y = 4
print(n(points[0].x) .. n(points[1].y))
print(n(ffi.sizeof(points)))
print(n(ffi.sizeof(points[0])))

local filled = ffi.new("uint8_t[4]", 7)
print(n(filled[0]) .. n(filled[3]))
