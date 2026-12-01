-- ffi/404_array_fill_integer_wrap.lua -- deterministic integer width
-- truncation in cdata-array fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local src = ffi.new("int64_t[3]", {-1, 0x7fffffffffffffff, 0x100000000})
  local a = ffi.new("int8_t[3]")
  ffi.array_fill(a, src, 3)
  H.eq(a[0], -1, "signed low byte")
  H.eq(a[1], -1, "signed high byte")
  H.eq(a[2], 0, "signed wrap zero")
end

do
  local src = ffi.new("uint8_t[2]", {255, 128})
  local a = ffi.new("int8_t[2]")
  ffi.array_fill(a, src, 2)
  H.eq(a[0], -1, "unsigned 255 to signed")
  H.eq(a[1], -128, "unsigned 128 to signed")
end

do
  local src = ffi.new("int16_t[2]", {-1, -256})
  local a = ffi.new("uint8_t[2]")
  ffi.array_fill(a, src, 2)
  H.eq(a[0], 255, "signed -1 to unsigned")
  H.eq(a[1], 0, "signed -256 to unsigned")
end

do
  local src = ffi.new("int64_t[2]", {0x123456789abcdef0, -1})
  local a = ffi.new("int32_t[2]")
  ffi.array_fill(a, src, 2)
  H.eq(a[0], ffi.cast("int32_t", 0x9abcdef0), "int64 to int32 high")
  H.eq(a[1], -1, "int64 to int32 negative")
end

do
  local src = ffi.new("int[3]", {0, 1, 2})
  local b = ffi.new("_Bool[3]")
  ffi.array_fill(b, src, 3)
  H.eq(b[0], false, "bool zero")
  H.eq(b[1], true, "bool one")
  local d = ffi.new("double[1]", {2.5})
  local i = ffi.new("int[1]")
  ffi.array_fill(i, d, 1)
  H.eq(i[0], 2, "float truncation")
end

print("ffi/404_array_fill_integer_wrap ok")
