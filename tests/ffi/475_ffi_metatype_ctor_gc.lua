-- tests/ffi/475_ffi_metatype_ctor_gc.lua -- metatype __new constructors and
-- the default metatype __gc finalizer.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct M475Point { int x; int y; } M475Point;
typedef struct M475Final { int id; } M475Final;
]]

-- __new sees the CType object and the original arguments; it fills defaults
-- through ffi.new, which bypasses __new.
local seen_type = false
local Point
Point = ffi.metatype("M475Point", {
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

local p = Point(3, 4)
H.eq(p.x, 3, "__new argument x")
H.eq(p.y, 4, "__new argument y")
H.eq(p:sum(), 7, "__new result method")
H.check(seen_type, "__new receives the CType object")
H.eq(Point(7).x, 7, "default y keeps the given x")
H.eq(Point(7).y, 22, "__new y default")
H.eq(Point().x, 11, "__new x default")
H.eq(Point().y, 22, "__new y default with no arguments")
H.raises(function () return Point(-1) end, "negative x",
         "__new error propagates")

local direct = ffi.new(Point, 5, 6)
H.eq(direct.x, 5, "ffi.new bypasses __new x")
H.eq(direct.y, 6, "ffi.new bypasses __new y")

-- The metatype __gc runs exactly once per object.  Counts are keyed by the
-- object's field so collection order does not matter.
local counts = {}
local Final = ffi.metatype("M475Final", {
  __gc = function (self)
    counts[self.id] = (counts[self.id] or 0) + 1
  end,
})
do
  local a = Final(1)
  local b = Final(2)
  local c = Final(3)
end
collectgarbage("collect")
collectgarbage("collect")
H.eq(counts[1], 1, "first finalizer run")
H.eq(counts[2], 1, "second finalizer run")
H.eq(counts[3], 1, "third finalizer run")

local kept = Final(9)
collectgarbage("collect")
collectgarbage("collect")
H.eq(counts[9], nil, "live object is not finalized")
kept = nil
collectgarbage("collect")
collectgarbage("collect")
H.eq(counts[9], 1, "released object is finalized once")
collectgarbage("collect")
collectgarbage("collect")
H.eq(counts[9], 1, "finalizer is not run twice")
H.eq(counts[1], 1, "earlier finalizer still ran once")

print("ffi/475_ffi_metatype_ctor_gc ok")
