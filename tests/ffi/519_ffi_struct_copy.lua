-- ffi/519_ffi_struct_copy.lua -- copying aggregate cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F519Pair { int x; int y; };
]]

do
  local a = ffi.new("struct F519Pair", {1, 2})
  local b = ffi.new("struct F519Pair")
  ffi.copy(ffi.cast("void *", b), ffi.cast("void *", a), ffi.sizeof(a))
  H.eq(b.x, 1, "copy x")
  H.eq(b.y, 2, "copy y")
end

do
  local a = ffi.new("struct F519Pair", {3, 4})
  local arr = ffi.new("struct F519Pair[1]")
  arr[0] = a
  H.eq(arr[0].x, 3, "array assign x")
  H.eq(arr[0].y, 4, "array assign y")
end

do
  local arr = ffi.new("struct F519Pair[2]", {{1, 2}, {3, 4}})
  arr[0] = arr[1]
  H.eq(arr[0].x, 3, "element assign x")
  H.eq(arr[0].y, 4, "element assign y")
end

do
  local a = ffi.new("struct F519Pair", {5, 6})
  local b = ffi.new("struct F519Pair", {7, 8})
  ffi.copy(ffi.cast("void *", b), ffi.cast("void *", a), ffi.sizeof("int"))
  H.eq(b.x, 5, "partial x")
  H.eq(b.y, 8, "partial y retained")
end

do
  local a = ffi.new("struct F519Pair", {9, 10})
  local arr = ffi.new("struct F519Pair[1]")
  arr[0] = a
  a.x = 11
  H.eq(arr[0].x, 9, "copy is independent")
end

print("ffi/519_ffi_struct_copy ok")
