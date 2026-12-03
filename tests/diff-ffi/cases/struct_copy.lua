-- diff-ffi/struct_copy.lua -- nested structs and array members.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct inner { int a; int b; };
struct outer { struct inner one; struct inner two; int values[3]; };
]]
local outer = ffi.new("struct outer")
outer.one.a = 1
outer.one.b = 2
outer.two.a = 3
outer.two.b = 4
outer.values[0] = 5
outer.values[2] = 7
print(n(outer.one.a) .. n(outer.two.b) .. n(outer.values[0]) .. n(outer.values[2]))

local copy = ffi.new("struct outer", outer)
copy.one.a = 10
print(n(outer.one.a) .. "," .. n(copy.one.a))

local inner = ffi.new("struct inner", { a = 8, b = 9 })
outer.two = inner
print(n(outer.two.a) .. "," .. n(outer.two.b))

local array = ffi.new("struct inner[2]")
array[0].a = 11
array[1] = inner
print(n(array[0].a) .. "," .. n(array[1].b))
print(n(ffi.sizeof("struct outer")))
