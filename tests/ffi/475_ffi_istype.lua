-- ffi/475_ffi_istype.lua -- istype across scalar, array, pointer and const.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F475Item { int x; };
]]

do
  H.eq(ffi.istype("int", ffi.new("int", 3)), true, "int istype")
  H.eq(ffi.istype("double", ffi.new("int", 3)), false, "int not double")
end

do
  H.eq(ffi.istype("int[3]", ffi.new("int[3]")), true, "array istype")
  H.eq(ffi.istype("int[2]", ffi.new("int[3]")), false, "array length")
end

do
  H.eq(ffi.istype("int *", ffi.new("int *")), true, "pointer istype")
  H.eq(ffi.istype("int *", ffi.new("int[1]")), false, "array not pointer")
end

do
  H.eq(ffi.istype("const int", ffi.new("const int")), true, "const int")
  H.eq(ffi.istype("struct F475Item", ffi.new("struct F475Item")), true,
       "struct istype")
end

do
  H.eq(ffi.istype("struct F475Item", ffi.new("int")), false,
       "struct not int")
end

print("ffi/475_ffi_istype ok")
