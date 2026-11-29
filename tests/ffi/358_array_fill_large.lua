-- ffi/358_array_fill_large.lua -- large pattern and block fills stay exact.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; double y; } F358_Item;
]]

do
  local n = 100000
  local a = ffi.new("int32_t[?]", n)
  ffi.array_fill(a, 0x12345678)
  H.eq(a[0], 0x12345678, "large pattern first")
  H.eq(a[n // 2], 0x12345678, "large pattern middle")
  H.eq(a[n - 1], 0x12345678, "large pattern last")
end

do
  local n = 20000
  local a = ffi.new("F358_Item[?]", n)
  local s = ffi.new("F358_Item", {x = -3, y = 1.25})
  ffi.array_fill(a, s)
  H.eq(a[0].x, -3, "large struct first x")
  H.eq(a[n - 1].y, 1.25, "large struct last y")
end

do
  local n = 100000
  local src = ffi.new("double[?]", n)
  for i = 0, n - 1 do src[i] = i + 0.5 end
  local dst = ffi.new("double[?]", n)
  ffi.array_fill(dst, src, n - 10, 10, 0)
  H.eq(dst[10], 0.5, "large block first")
  H.eq(dst[n - 1], n - 10.5, "large block last")
  H.eq(dst[9], 0.0, "large block start untouched")
end

do
  local n = 50000
  local src = ffi.new("int32_t[?]", n)
  local dst = ffi.new("int32_t[?]", n)
  for i = 0, n - 1 do src[i] = i end
  ffi.array_fill(dst, src, n, 0, 0)
  H.eq(dst[0], 0, "large mixed first")
  H.eq(dst[n - 1], n - 1, "large mixed last")
end

do
  local a = ffi.new("int[3]", {1, 2, 3})
  ffi.array_fill(a, 9, 0, 0)
  H.eq(a[0], 1, "large zero count first")
  H.eq(a[2], 3, "large zero count last")
end

print("ffi/358_array_fill_large ok")
