-- diff-ffi/metatype_extra.lua -- __new, inheritance and __call via metatype.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
typedef struct { int x; int y; } point_t;
]]
local parent = {
  sum = function (self) return self.x + self.y end,
  scaled = function (self, factor) return parent.sum(self) * factor end,
}
local child = setmetatable({
  product = function (self) return self.x * self.y end,
}, { __index = parent })

local point_type = ffi.metatype("point_t", {
  __new = function (ct, x, y)
    local point = ffi.new(ct)
    point.x = x or 0
    point.y = y or 0
    return point
  end,
  __index = child,
  __call = function (self, factor)
    return self.x * factor, self.y * factor
  end,
})

local point = point_type(3, 4)
print(n(point:sum()))
print(n(point:product()))
print(n(point:scaled(2)))
local scaled_x, scaled_y = point(10)
print(n(scaled_x) .. "," .. n(scaled_y))
local raw = ffi.new("point_t")
print(n(raw.x) .. "," .. n(raw.y))
print(n(ffi.sizeof(point_type)))
