-- ffi/377_array_fill_table_single_ptr.lua -- one-element table pointer
-- values use the direct scalar path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
typedef int (*F377_Fn)(int);
]]

do
  local x = ffi.new("int[2]", {7, 8})
  local a = ffi.new("int *[1]")
  ffi.array_fill(a, {x}, 1)
  H.eq(a[0][0], 7, "int pointer first")
  H.eq(a[0][1], 8, "int pointer second")
end

do
  local x = ffi.new("int[1]", {5})
  local a = ffi.new("void *[1]")
  ffi.array_fill(a, {x}, 1)
  H.eq(ffi.cast("int *", a[0])[0], 5, "void pointer")
end

do
  local f = ffi.cast("F377_Fn", ffi.C.abs)
  local a = ffi.new("F377_Fn[1]")
  ffi.array_fill(a, {f}, 1)
  H.eq(a[0](-6), 6, "function pointer callable")
end

do
  local a = ffi.new("int *[1]")
  local keep = ffi.cast("int *", 1)
  a[0] = keep
  H.raises(function () ffi.array_fill(a, {"bad"}, 1) end,
           "cannot convert")
  H.eq(a[0], keep, "pointer invalid atomic")
end

do
  local x = ffi.new("int[1]", {4})
  local a = ffi.new("int *[2]")
  ffi.array_fill(a, {x}, 1, 1)
  H.eq(a[0], nil, "pointer offset start")
  H.eq(a[1][0], 4, "pointer offset value")
end

print("ffi/377_array_fill_table_single_ptr ok")
