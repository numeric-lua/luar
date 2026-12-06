-- ffi/487_ffi_metatype_methods.lua -- metatype methods, constructors and
-- comparison hooks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local mt = {
  __index = {
    sum = function (self) return self.x + self.y end,
    scale = function (self, k) self.x = self.x * k; self.y = self.y * k end,
  },
  __new = function (ct, x, y)
    local v = ffi.new(ct)
    v.x, v.y = x, y
    return v
  end,
  __tostring = function (self) return "F487(" .. self.x .. "," .. self.y .. ")" end,
  __eq = function (a, b) return a.x == b.x and a.y == b.y end,
}

local ct = ffi.metatype("struct F487Item { int x; int y; }", mt)

do
  local v = ct(2, 3)
  H.eq(v:sum(), 5, "method sum")
end

do
  local v = ct(2, 3)
  v:scale(4)
  H.eq(v.x, 8, "method mutates x")
  H.eq(v.y, 12, "method mutates y")
end

do
  local v = ct(1, 2)
  H.eq(tostring(v), "F487(1,2)", "__tostring")
end

do
  local a, b = ct(1, 2), ct(1, 2)
  local c = ct(2, 1)
  H.eq(a == b, true, "__eq equal")
  H.eq(a == c, false, "__eq unequal")
end

do
  local v = ct(5, 6)
  H.eq(v.x, 5, "constructor x")
  H.eq(v.y, 6, "constructor y")
end

print("ffi/487_ffi_metatype_methods ok")
