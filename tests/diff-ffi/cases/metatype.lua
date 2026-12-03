-- diff-ffi/metatype.lua -- ffi.metatype methods and constructors.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct point { int x; int y; };
]]
local point
point = ffi.metatype("struct point", {
  __index = {
    sum = function (self) return self.x + self.y end,
    moved = function (self, dx, dy)
      return point(self.x + dx, self.y + dy)
    end,
  },
})
local p = point(3, 4)
print(n(p:sum()))
local q = p:moved(10, 20)
print(n(q.x) .. "," .. n(q.y))
