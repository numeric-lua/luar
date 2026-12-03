-- diff-ffi/types_extra.lua -- ctype identity, istype and ctype constructors.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function f (v) return string.format("%.1f", tonumber(v)) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
typedef int int_alias;
struct box { int a; double b; };
]]
local int_type = ffi.typeof("int")
print(b(int_type == ffi.typeof("int")))
print(b(int_type == ffi.typeof("int_alias")))
print(b(int_type == ffi.typeof("long")))
print(b(ffi.istype(int_type, ffi.new("int"))))
print(b(ffi.istype(int_type, ffi.new("long"))))
print(b(ffi.istype(int_type, 1)))
print(b(ffi.istype("int[?]", ffi.new("int[?]", 3))))
print(n(ffi.sizeof(ffi.typeof("struct box"))))
print(n(ffi.alignof(ffi.typeof("struct box"))))

local box_type = ffi.typeof("struct box")
local box = box_type(2, 3.5)
print(n(box.a) .. "," .. f(box.b))
print(b(ffi.istype(box_type, box)))
print(n(ffi.sizeof(box)))
