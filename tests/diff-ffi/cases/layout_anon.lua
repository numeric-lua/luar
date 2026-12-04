-- diff-ffi/layout_anon.lua -- anonymous members, nested arrays, bitfields
-- and flexible array members.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function f (v) return string.format("%.2f", tonumber(v)) end

ffi.cdef[[
struct Anon {
  int tag;
  union { int i; double d; };
  struct { short a; short b; };
};
struct NestedArr { int a[2][3]; char c; };
struct BitPack {
  unsigned char a:3;
  unsigned int b:12;
  unsigned char c:4;
  int d;
};
struct BitSigned { char a:3; char b:5; char c:2; };
struct BitZero { unsigned int a:3; unsigned int :0; unsigned int b:5; };
struct FAM { int n; char data[]; };
]]

-- Anonymous union and struct members are addressed directly by name.
print("anon-size", n(ffi.sizeof("struct Anon")), n(ffi.alignof("struct Anon")))
print("anon-off", n(ffi.offsetof("struct Anon", "tag")),
      n(ffi.offsetof("struct Anon", "i")),
      n(ffi.offsetof("struct Anon", "d")),
      n(ffi.offsetof("struct Anon", "a")),
      n(ffi.offsetof("struct Anon", "b")))
local anon = ffi.new("struct Anon")
anon.tag = 7
anon.i = 65
anon.a = 3
anon.b = 4
print("anon-field", n(anon.tag), n(anon.i), n(anon.a), n(anon.b))
anon.d = 2.5
print("anon-d", f(anon.d))

-- Nested arrays keep their row length and element size.
print("arr-size", n(ffi.sizeof("struct NestedArr")),
      n(ffi.offsetof("struct NestedArr", "a")),
      n(ffi.offsetof("struct NestedArr", "c")))
print("arr-inner", n(ffi.sizeof("int[2][3]")), n(ffi.sizeof("int[3]")),
      n(ffi.sizeof("int")))
local nested = ffi.new("struct NestedArr", { a = { { 1, 2, 3 }, { 4, 5, 6 } }, c = 9 })
nested.a[1][2] = 42
print("arr-val", n(nested.a[0][1]), n(nested.a[1][2]), n(nested.c))

-- Adjacent bitfields pack into the declared storage units.
print("bit-size", n(ffi.sizeof("struct BitPack")),
      n(ffi.offsetof("struct BitPack", "d")))
local bits = ffi.new("struct BitPack")
bits.a = 5
bits.b = 3000
bits.c = 9
bits.d = -7
print("bit-val", n(bits.a), n(bits.b), n(bits.c), n(bits.d))
bits.a = 7
bits.b = 4095
bits.c = 15
print("bit-max", n(bits.a), n(bits.b), n(bits.c))
print("bit-sign-size", n(ffi.sizeof("struct BitSigned")))
local signed = ffi.new("struct BitSigned")
signed.a = -1
signed.b = -2
signed.c = 1
print("bit-sign", n(signed.a), n(signed.b), n(signed.c))
print("bit-zero", n(ffi.sizeof("struct BitZero")),
      n(ffi.offsetof("struct BitZero", "b")))

-- A flexible array member does not contribute to the struct size; only its
-- sizeof/offsetof behavior is portable (element access differs in LuaJIT).
print("fam-size", n(ffi.sizeof("struct FAM")),
      n(ffi.offsetof("struct FAM", "data")),
      n(ffi.alignof("struct FAM")))
local raw = ffi.new("char[16]")
local fam = ffi.cast("struct FAM *", raw)
fam.n = 3
print("fam-val", n(fam.n))
