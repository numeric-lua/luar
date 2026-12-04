-- diff-ffi/metatype_ctor_gc.lua -- metatype __new constructors and the
-- default __gc finalizer.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
typedef struct CtorPoint { int x; int y; } CtorPoint;
typedef struct Finalized { int id; } Finalized;
]]

-- __new receives the CType object, the original arguments and supplies
-- defaults; errors propagate to the caller.
local seen_type = false
local Point
Point = ffi.metatype("CtorPoint", {
  __new = function (ct, x, y)
    seen_type = rawequal(ct, Point)
    if x ~= nil and x < 0 then error("negative x") end
    local p = ffi.new(ct)
    p.x = x or 11
    p.y = y or 22
    return p
  end,
  __index = { sum = function (self) return self.x + self.y end },
})

local a = Point(3, 4)
print("args", n(a.x) .. "," .. n(a.y) .. "," .. n(a:sum()))
print("type", b(seen_type))
local d = Point(7)
print("defaults", n(d.x) .. "," .. n(d.y))
local z = Point()
print("all-defaults", n(z.x) .. "," .. n(z.y))
local ok = pcall(Point, -1)
print("error", b(ok))

-- A metatype __gc is the default finalizer.  Only counts and per-object
-- counts are observed, never collection order.
local counts = {}
local Finalized = ffi.metatype("Finalized", {
  __gc = function (self)
    counts[self.id] = (counts[self.id] or 0) + 1
  end,
})
do
  local x = Finalized(1)
  local y = Finalized(2)
  local z = Finalized(3)
end
collectgarbage("collect")
collectgarbage("collect")
for i = 1, 3 do print("finalized", i, n(counts[i] or 0)) end

local kept = Finalized(9)
collectgarbage("collect")
collectgarbage("collect")
print("kept", n(counts[9] or 0))
kept = nil
collectgarbage("collect")
collectgarbage("collect")
print("released", n(counts[9] or 0))

collectgarbage("collect")
collectgarbage("collect")
local stable = 0
for i = 1, 3 do stable = stable + (counts[i] or 0) end
print("stable", n(stable))
