-- ffi/482_ffi_typeof_value.lua -- typeof on cdata values.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F482Item { int x; };
int abs(int);
]]

do
  local x = ffi.new("int", 3)
  H.eq(ffi.sizeof(ffi.typeof(x)), ffi.sizeof("int"), "typeof scalar value")
end

do
  local a = ffi.new("int[3]")
  H.eq(ffi.sizeof(ffi.typeof(a)), 3 * ffi.sizeof("int"),
       "typeof array value")
end

do
  local s = ffi.new("struct F482Item", {x = 1})
  H.eq(ffi.sizeof(ffi.typeof(s)), ffi.sizeof("struct F482Item"),
       "typeof struct value")
end

do
  local p = ffi.cast("void *", 0)
  H.eq(ffi.istype("void *", ffi.new(ffi.typeof(p))), true,
       "typeof pointer usable as constructor")
end

do
  local ok = pcall(ffi.typeof, 3)
  H.eq(ok, false, "typeof non-cdata rejected")
end

print("ffi/482_ffi_typeof_value ok")
