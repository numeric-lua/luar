-- ffi/357_array_fill_empty_table.lua -- empty table sources are no-ops even
-- on NULL destinations (no zero-length memmove on NULL).
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local p = ffi.cast("int *", 0)
  H.eq(ffi.array_fill(p, {}), p, "empty table NULL")
end

do
  local a = ffi.new("int[2]", {1, 2})
  H.eq(ffi.array_fill(a, {}), a, "empty table array")
  H.eq(a[0], 1, "empty table first")
  H.eq(a[1], 2, "empty table second")
end

do
  local a = ffi.new("int[2]", {3, 4})
  ffi.array_fill(a, {}, nil, 2)
  H.eq(a[0], 3, "empty table offset start")
  H.eq(a[1], 4, "empty table offset tail")
end

do
  local t = setmetatable({}, {__len = function () return 0 end})
  local a = ffi.new("int[1]", {5})
  ffi.array_fill(a, t)
  H.eq(a[0], 5, "zero-length metatable table")
end

do
  local p = ffi.cast("int *", 0)
  local src = ffi.new("int[0]")
  H.eq(ffi.array_fill(p, src), p, "empty cdata NULL")
  H.eq(ffi.array_fill(p, src, 0), p, "empty cdata explicit zero")
end

print("ffi/357_array_fill_empty_table ok")
