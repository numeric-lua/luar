-- tests/ffi/471_ffi_layout_anon.lua -- anonymous members, nested arrays,
-- bitfield packing and flexible array members.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/471_ffi_layout_anon: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")

ffi.cdef[[
struct L471Anon {
  int tag;
  union { int i; double d; };
  struct { short a; short b; };
};
struct L471NestedArr { int a[2][3]; char c; };
struct L471BitPack {
  unsigned char a:3;
  unsigned int b:12;
  unsigned char c:4;
  int d;
};
struct L471BitSigned { char a:3; char b:5; char c:2; };
struct L471BitZero { unsigned int a:3; unsigned int :0; unsigned int b:5; };
struct L471FAM { int n; char data[]; };
]]

-- Anonymous union/struct members share the enclosing struct's layout and are
-- addressed directly by member name.
H.eq(ffi.sizeof("struct L471Anon"), 24, "anonymous members: size")
H.eq(ffi.alignof("struct L471Anon"), 8, "anonymous members: alignment")
H.eq(ffi.offsetof("struct L471Anon", "tag"), 0)
H.eq(ffi.offsetof("struct L471Anon", "i"), 8, "anonymous union member offset")
H.eq(ffi.offsetof("struct L471Anon", "d"), 8, "anonymous union member alias offset")
H.eq(ffi.offsetof("struct L471Anon", "a"), 16, "anonymous struct member offset")
H.eq(ffi.offsetof("struct L471Anon", "b"), 18, "anonymous struct member offset")
local anon = ffi.new("struct L471Anon")
anon.tag = 7
anon.i = 65
anon.a = 3
anon.b = 4
H.eq(anon.tag, 7, "tag field")
H.eq(anon.i, 65, "anonymous union field")
H.eq(anon.a, 3, "anonymous struct field")
H.eq(anon.b, 4, "anonymous struct field")
anon.d = 2.5
H.near(anon.d, 2.5, 1e-12, "writing the other union member")

-- Nested arrays.
H.eq(ffi.sizeof("struct L471NestedArr"), 28, "nested-array struct size")
H.eq(ffi.offsetof("struct L471NestedArr", "a"), 0)
H.eq(ffi.offsetof("struct L471NestedArr", "c"), 24)
H.eq(ffi.sizeof("int[2][3]"), 24, "nested array size")
H.eq(ffi.sizeof("int[3]"), 12, "row size")
H.eq(ffi.sizeof("int"), 4, "element size")
local nested = ffi.new("struct L471NestedArr",
                       { a = { { 1, 2, 3 }, { 4, 5, 6 } }, c = 9 })
H.eq(nested.a[0][1], 2, "nested initializer")
nested.a[1][2] = 42
H.eq(nested.a[1][2], 42, "nested array write")
H.eq(nested.c, 9, "field after a nested array")

-- Bitfield packing.
H.eq(ffi.sizeof("struct L471BitPack"), 8, "mixed bitfield struct size")
H.eq(ffi.offsetof("struct L471BitPack", "d"), 4, "field after bitfields")
local bits = ffi.new("struct L471BitPack")
bits.a = 5
bits.b = 3000
bits.c = 9
bits.d = -7
H.eq(bits.a, 5, "3-bit field")
H.eq(bits.b, 3000, "12-bit field")
H.eq(bits.c, 9, "4-bit field")
H.eq(bits.d, -7, "field after the bitfield storage unit")
bits.a = 7
bits.b = 4095
bits.c = 15
H.eq(bits.a, 7, "3-bit field maximum")
H.eq(bits.b, 4095, "12-bit field maximum")
H.eq(bits.c, 15, "4-bit field maximum")

H.eq(ffi.sizeof("struct L471BitSigned"), 2, "signed bitfields share a unit")
H.eq(ffi.alignof("struct L471BitSigned"), 1)
local signed = ffi.new("struct L471BitSigned")
signed.a = -1
signed.b = -2
signed.c = 1
H.eq(signed.a, -1, "signed 3-bit field")
H.eq(signed.b, -2, "signed 5-bit field")
H.eq(signed.c, 1, "signed 2-bit field")

H.eq(ffi.sizeof("struct L471BitZero"), 8, "zero-width bitfield starts a new unit")
H.eq(ffi.offsetof("struct L471BitZero", "b"), 4, "field after a zero-width bitfield")

-- A flexible array member contributes no bytes to sizeof but is offset right
-- after the last fixed member; storage comes from the surrounding object.
H.eq(ffi.sizeof("struct L471FAM"), 4, "flexible array member size")
H.eq(ffi.offsetof("struct L471FAM", "data"), 4, "flexible array member offset")
H.eq(ffi.alignof("struct L471FAM"), 4)
local raw = ffi.new("char[16]")
local fam = ffi.cast("struct L471FAM *", raw)
fam.n = 3
H.eq(fam.n, 3, "fixed member before a flexible array")
-- Luar exposes the flexible member as a zero-length array, so element access
-- is rejected; only the sizeof/offsetof contract is asserted here.
H.raises(function () return fam.data[0] end, "out of bounds",
         "flexible array member access stays a zero-length array")

print("ffi/471_ffi_layout_anon ok")
