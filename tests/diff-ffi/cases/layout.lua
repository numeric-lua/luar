-- diff-ffi/layout.lua -- sizeof/alignof/offsetof and field access.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct point { int x; int y; };
struct mixed { char c; int i; double d; };
union u { int i; float f; };
typedef struct point point_t;
]]
print(n(ffi.sizeof("struct point")))
print(n(ffi.sizeof("struct mixed")))
print(n(ffi.alignof("struct mixed")))
print(n(ffi.offsetof("struct mixed", "c")))
print(n(ffi.offsetof("struct mixed", "i")))
print(n(ffi.offsetof("struct mixed", "d")))
print(n(ffi.sizeof("union u")))
print(n(ffi.sizeof("point_t")))
print(n(ffi.sizeof("int[3]")))

local p = ffi.new("struct point", 3, 4)
p.x = p.x + 1
print(n(p.x) .. "," .. n(p.y))
local mixed = ffi.new("struct mixed")
mixed.c = 65
mixed.i = 1000
mixed.d = 2.5
print(string.format("%d %d %.2f", math.floor(tonumber(mixed.c)),
  math.floor(tonumber(mixed.i)), tonumber(mixed.d)))
