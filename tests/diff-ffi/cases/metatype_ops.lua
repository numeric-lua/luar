-- diff-ffi/metatype_ops.lua -- metatype comparison and operator methods.
local ffi = require("ffi")
ffi.cdef[[
typedef struct { int x; int y; } vec_t;
typedef struct { int x; int y; } other_t;
typedef struct { int n; } len_t;
]]

local V = ffi.metatype("vec_t", {
  __eq = function (a, b)
    if type(a) ~= "cdata" or type(b) ~= "cdata" then return false end
    return a.x == b.x and a.y == b.y
  end,
  __lt = function (a, b)
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end,
  __le = function (a, b)
    if a.x ~= b.x then return a.x <= b.x end
    return a.y <= b.y
  end,
  __len = function (a) return a.x * 10 + a.y end,
  __concat = function (a, b)
    local function part (v)
      if type(v) == "string" then return v end
      return v.x .. ":" .. v.y
    end
    return part(a) .. "|" .. part(b)
  end,
  __tostring = function (a) return "vec(" .. a.x .. "," .. a.y .. ")" end,
})
local L = ffi.metatype("len_t", { __len = function (a) return a.n end })

local a, b, c = V(1, 2), V(1, 2), V(2, 0)
print(type(a), type(ffi.new("other_t")))
print(tostring(a == b), tostring(a == c), tostring(a ~= b), tostring(a ~= c))
print(tostring(a < c), tostring(c < a), tostring(a <= b), tostring(c <= a))
print(tostring(a > c), tostring(c >= a))
print(#a, #c, #L(7), #L(-3))
print(a .. "!", "?" .. a, a .. c)
print(tostring(a), #L(4))
print(tostring(a == ffi.new("other_t")))
print(tostring(a == 3), tostring(a == nil))
print((pcall(ffi.metatype, "int", {})))
print((pcall(ffi.metatype, "struct { int z; }", "nope")))
print((pcall(ffi.metatype, "struct { int z; }", {})))
