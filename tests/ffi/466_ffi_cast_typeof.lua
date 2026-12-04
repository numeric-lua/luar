-- tests/ffi/466_ffi_cast_typeof.lua -- ffi.cast/ffi.typeof identity and
-- ctype-vs-cdata forms.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/466_ffi_cast_typeof: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")

ffi.cdef[[
typedef struct { int a; } luar_cast_box_t;
]]
local int_t = ffi.typeof("int")
local box_t = ffi.typeof("luar_cast_box_t")

H.eq(type(int_t), "cdata")
H.check(tostring(int_t):match("^ctype<") ~= nil,
       "a ctype renders as ctype<...>")
H.check(ffi.typeof(int_t) == int_t, "ffi.typeof(ctype) returns the ctype")
H.check(ffi.typeof(ffi.new("int")) == int_t, "ffi.typeof(cdata) returns its ctype")
H.check(ffi.typeof("int *") == ffi.typeof("int*"),
        "spacing does not change ctype identity")
H.check(ffi.typeof(ffi.new("int[3]")) == ffi.typeof("int[3]"),
        "array cdata maps back to the array ctype")
H.check(ffi.typeof(ffi.new("luar_cast_box_t")) == box_t,
        "struct cdata maps back to the struct ctype")

local c1 = ffi.cast(int_t, 3.9)
H.eq(type(c1), "cdata")
H.check(ffi.typeof(c1) == int_t, "cast result carries the target ctype")
H.eq(tonumber(c1), 3)
local c2 = ffi.cast("int", 4.9)
H.check(c1 == 3 and c2 == 4, "integer casts truncate toward zero")
H.check(ffi.istype(int_t, c1), "istype accepts a ctype and a cast cdata")
H.check(ffi.istype("int", c2), "istype accepts a type name and a cast cdata")

local p = ffi.new("int[1]", { 42 })
local addr = ffi.cast("intptr_t", p)
local back = ffi.cast("int *", addr)
H.check(back == p, "intptr_t round-trip preserves the pointer")
H.eq(tonumber(back[0]), 42)
H.check(ffi.cast("void *", p) == p, "void * cast preserves the pointer")

H.raises(function () return ffi.cast("no_such_type_286", 1) end,
         "C type")
H.raises(function () return ffi.typeof("no_such_type_286") end,
         "C type")
H.raises(function () return ffi.cast("int") end, "value expected")
print("ffi/466_ffi_cast_typeof ok")
