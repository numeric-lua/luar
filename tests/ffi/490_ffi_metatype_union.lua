-- ffi/490_ffi_metatype_union.lua -- metatypes on unions.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local mt = {
  __index = {
    asint = function (self) return self.i end,
    asdouble = function (self) return self.d end,
  },
  __new = function (ct, i) local v = ffi.new(ct); v.i = i; return v end,
  __eq = function (a, b) return a.i == b.i end,
  __tostring = function (self) return "U490(" .. self.i .. ")" end,
}

local ct = ffi.metatype("union F490U { int i; double d; }", mt)

do
  local v = ct(7)
  H.eq(v:asint(), 7, "union method")
  H.eq(v.i, 7, "union field")
end

do
  local v = ct(3)
  v.d = 1.5
  H.eq(v:asdouble(), 1.5, "union double view")
end

do
  local a, b = ct(5), ct(5)
  H.eq(a == b, true, "union __eq")
end

do
  local v = ct(9)
  H.eq(tostring(v), "U490(9)", "union __tostring")
end

do
  ffi.cdef "struct F490S { int i; };"
  ffi.metatype("struct F490S", {__index = {s = function () return 1 end}})
  local s = ffi.new("struct F490S")
  H.eq(s:s(), 1, "struct metatype still works")
end

print("ffi/490_ffi_metatype_union ok")
