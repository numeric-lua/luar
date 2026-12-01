-- ffi/401_array_fill_strided_convert.lua -- strided cdata scalar conversion.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; } F401_Item;
]]

do
  local src = ffi.new("int32_t[5]", {1, 2, 3, 4, 5})
  local a = ffi.new("double[3]")
  ffi.array_fill(a, src, 3, 0, 0, 1, 2)
  H.eq(a[0], 1.0, "int to double first")
  H.eq(a[1], 3.0, "int to double second")
  H.eq(a[2], 5.0, "int to double third")
end

do
  local src = ffi.new("double[5]", {1.5, 2.5, 3.5, 4.5, 5.5})
  local a = ffi.new("int32_t[3]")
  ffi.array_fill(a, src, 3, 0, 0, 1, 2)
  H.eq(a[0], 1, "double to int first")
  H.eq(a[1], 3, "double to int second")
  H.eq(a[2], 5, "double to int third")
end

do
  local src = ffi.new("uint8_t[4]", {255, 1, 2, 3})
  local a = ffi.new("int16_t[2]")
  ffi.array_fill(a, src, 2, 0, 1, 1, 2)
  H.eq(a[0], 1, "unsigned to signed first")
  H.eq(a[1], 3, "unsigned to signed second")
end

do
  local src = ffi.new("_Bool[4]", {true, false, true, false})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, src, 2, 0, 0, 1, 2)
  H.eq(a[0], 1, "bool to int first")
  H.eq(a[1], 1, "bool to int second")
  local b = ffi.new("_Bool[2]")
  local n = ffi.new("int[3]", {0, 1, 2})
  ffi.array_fill(b, n, 2, 0, 0, 1, 2)
  H.eq(b[0], false, "int to bool first")
  H.eq(b[1], true, "int to bool second")
end

do
  local src = ffi.new("F401_Item[2]", {{x = 1}, {x = 2}})
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, src, 1, 0, 0, 1, 2) end,
           "incompatible source element type")
  H.eq(a[0], 7, "conversion error atomic")
end

print("ffi/401_array_fill_strided_convert ok")
