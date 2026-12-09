-- ffi/518_ffi_new_struct_init.lua -- positional/table aggregate setup.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F518Pair { int x; int y; };
union F518Union { int i; double d; };
]]

do
  local v = ffi.new("struct F518Pair", 1, 2)
  H.eq(v.x, 1, "positional x")
  H.eq(v.y, 2, "positional y")
end

do
  local v = ffi.new("struct F518Pair", 3)
  H.eq(v.x, 3, "short initializer x")
  H.eq(v.y, 0, "short initializer zero")
end

do
  H.raises(function () ffi.new("struct F518Pair", 1, 2, 3) end,
           "too many initializers")
end

do
  local u = ffi.new("union F518Union", {i = 7})
  H.eq(u.i, 7, "union table")
end

do
  local a = ffi.new("struct F518Pair[2]", {{1, 2}, {3, 4}})
  H.eq(a[0].x, 1, "array struct first")
  H.eq(a[1].y, 4, "array struct last")
end

print("ffi/518_ffi_new_struct_init ok")
