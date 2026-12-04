-- tests/ffi/465_ffi_metatype_ops.lua -- metatype comparison and operator
-- methods.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/465_ffi_metatype_ops: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")

ffi.cdef[[
typedef struct { int x; int y; } luar_mt_vec_t;
typedef struct { int x; int y; } luar_mt_other_t;
typedef struct { int n; } luar_mt_len_t;
]]

local V = ffi.metatype("luar_mt_vec_t", {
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
local L = ffi.metatype("luar_mt_len_t", { __len = function (a) return a.n end })

local a, b, c = V(1, 2), V(1, 2), V(2, 0)
H.eq(type(a), "cdata")
H.check(a == b, "__eq compares equal values")
H.check(not (a == c), "__eq compares unequal values")
H.check(a ~= c, "__ne uses __eq")
H.check(a < c, "__lt orders lexicographically")
H.check(not (c < a), "__lt is not symmetric")
H.check(a <= b, "__le accepts equality")
H.check(not (c <= a), "__le orders lexicographically")
H.check(c > a, "> reverses __lt")
H.check(c >= a, ">= reverses __le")
H.eq(#a, 12)
H.eq(#c, 20)
H.eq(#L(7), 7)
H.eq(#L(-3), -3)
H.eq(a .. "!", "1:2|!")
H.eq("?" .. a, "?|1:2")
H.eq(a .. c, "1:2|2:0")
H.eq(tostring(a), "vec(1,2)")
H.check(tostring(L(4)):match("^cdata<struct") ~= nil,
       "a metatype without __tostring keeps the cdata rendering")
H.check(not (a == ffi.new("luar_mt_other_t")),
        "different struct types compare false")
H.check(not (a == 3), "__eq receives non-cdata values and can reject them")
H.check(not (a == nil), "cdata never equals nil")
H.raises(function () return ffi.metatype("int", {}) end,
         "struct/union")
H.raises(function ()
  return ffi.metatype("struct { int luar_mt_z; }", "not a table")
end)
H.check(pcall(ffi.metatype, "struct { int luar_mt_z; }", {}),
        "an empty metatable is accepted")
print("ffi/465_ffi_metatype_ops ok")
