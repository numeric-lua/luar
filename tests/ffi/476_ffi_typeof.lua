-- ffi/476_ffi_typeof.lua -- typeof for builtins, arrays, structs and values.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F476Item { int a; double b; };
typedef int f476_int;
]]

do
  local ct = ffi.typeof("int")
  H.eq(type(ct), "cdata", "typeof returns cdata")
  H.eq(ffi.sizeof(ct), ffi.sizeof("int"), "typeof int size")
end

do
  H.eq(ffi.sizeof(ffi.typeof("int[3]")), 3 * ffi.sizeof("int"),
       "typeof array size")
end

do
  H.eq(ffi.sizeof(ffi.typeof("struct F476Item")),
       ffi.sizeof("struct F476Item"), "typeof struct size")
end

do
  H.eq(ffi.sizeof(ffi.typeof("f476_int")), ffi.sizeof("int"),
       "typeof typedef size")
end

do
  local ct = ffi.typeof("struct F476Missing")
  local ok = pcall(ffi.sizeof, ct)
  H.eq(ok, false, "incomplete typeof rejected by sizeof")
end

print("ffi/476_ffi_typeof ok")
