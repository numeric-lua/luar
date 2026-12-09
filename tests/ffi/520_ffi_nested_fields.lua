-- ffi/520_ffi_nested_fields.lua -- nested struct, array and pointer fields.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F520Inner { int a; int b; };
struct F520Outer { struct F520Inner inner; int arr[3]; int *p; };
]]

do
  local v = ffi.new("struct F520Outer", {{1, 2}, {3, 4, 5}})
  H.eq(v.inner.a, 1, "nested a")
  H.eq(v.inner.b, 2, "nested b")
end

do
  local v = ffi.new("struct F520Outer", {{1, 2}, {3, 4, 5}})
  H.eq(v.arr[0], 3, "array first")
  H.eq(v.arr[2], 5, "array last")
end

do
  local v = ffi.new("struct F520Outer")
  v.inner.a = 7
  H.eq(v.inner.a, 7, "nested write")
end

do
  local v = ffi.new("struct F520Outer")
  v.arr[1] = 8
  H.eq(v.arr[1], 8, "array write")
end

do
  local v = ffi.new("struct F520Outer")
  v.p = ffi.cast("int *", v.arr)
  v.p[2] = 9
  H.eq(v.arr[2], 9, "pointer field aliases array")
  H.eq(ffi.offsetof("struct F520Outer", "inner"), 0, "nested offset")
end

print("ffi/520_ffi_nested_fields ok")
