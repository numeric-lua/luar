-- tests/ffi/476_ffi_layout_matrix.lua -- sizeof/alignof/offsetof matrix for
-- scalars, arrays, nested structs and unions, packed structs and pointers.
-- Flexible array members are deliberately not part of this matrix.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
struct MxNested { char c; int i; };
union MxUnion { char c; int i; double d; };
struct MxOuter { char c; struct MxNested n; union MxUnion u; };
struct MxDeep { struct MxOuter o; char tail; };
struct MxArrayNest { struct MxNested items[2]; int tail; };
union MxNestedUnion { struct MxNested n; struct { int a; int b; } pair; };
union MxUnionArr { char c[5]; int i; };
struct MxPacked { char c; int i; double d; } __attribute__((packed));
struct MxPackedNest { char c; struct MxNested n; } __attribute__((packed));
struct MxPacked2 { char c; short s; int i; } __attribute__((packed));
#pragma pack(push, 2)
struct MxPack2 { char c; int i; double d; };
#pragma pack(pop)
#pragma pack(push, 1)
struct MxPragma1 { char c; struct MxNested n; double d; };
struct MxPragmaPair { char c; int i; };
#pragma pack(pop)
typedef int MxInt3[3];
typedef struct MxNested MxNested2[2];
]]

-- Expected values are the C ABI of the LP64 targets the suite runs on.
local matrix = {
  {"char", 1, 1},
  {"short", 2, 2},
  {"int", 4, 4},
  {"long", 8, 8},
  {"long long", 8, 8},
  {"float", 4, 4},
  {"double", 8, 8},
  {"bool", 1, 1},
  {"void *", 8, 8},
  {"char *", 8, 8},
  {"int *", 8, 8},
  {"double *", 8, 8},
  {"struct MxNested *", 8, 8},
  {"int (*)(int)", 8, 8},
  {"void (*)(void)", 8, 8},
  {"int[3]", 12, 4},
  {"int[2][3]", 24, 4},
  {"char[17]", 17, 1},
  {"double[5]", 40, 8},
  {"struct MxNested[2]", 16, 4},
  {"MxInt3", 12, 4},
  {"MxNested2", 16, 4},
  {"struct MxNested", 8, 4},
  {"union MxUnion", 8, 8},
  {"struct MxOuter", 24, 8},
  {"struct MxDeep", 32, 8},
  {"struct MxArrayNest", 20, 4},
  {"union MxNestedUnion", 8, 4},
  {"union MxUnionArr", 8, 4},
  {"struct MxPacked", 13, 1},
  {"struct MxPackedNest", 9, 1},
  {"struct MxPacked2", 7, 1},
  {"struct MxPack2", 14, 2},
  {"struct MxPragma1", 17, 1},
  {"struct MxPragmaPair", 5, 1},
}
for _, row in ipairs(matrix) do
  H.eq(ffi.sizeof(row[1]), row[2], row[1] .. " sizeof")
  H.eq(ffi.alignof(row[1]), row[3], row[1] .. " alignof")
end

local offsets = {
  {"struct MxOuter", "c", 0}, {"struct MxOuter", "n", 4},
  {"struct MxOuter", "u", 16},
  {"struct MxDeep", "o", 0}, {"struct MxDeep", "tail", 24},
  {"struct MxArrayNest", "items", 0}, {"struct MxArrayNest", "tail", 16},
  {"union MxNestedUnion", "n", 0}, {"union MxNestedUnion", "pair", 0},
  {"struct MxPacked", "c", 0}, {"struct MxPacked", "i", 1},
  {"struct MxPacked", "d", 5},
  {"struct MxPackedNest", "c", 0}, {"struct MxPackedNest", "n", 1},
  {"struct MxPacked2", "c", 0}, {"struct MxPacked2", "s", 1},
  {"struct MxPacked2", "i", 3},
  {"struct MxPack2", "c", 0}, {"struct MxPack2", "i", 2},
  {"struct MxPack2", "d", 6},
  {"struct MxPragma1", "c", 0}, {"struct MxPragma1", "n", 1},
  {"struct MxPragma1", "d", 9},
}
for _, row in ipairs(offsets) do
  H.eq(ffi.offsetof(row[1], row[2]), row[3],
       row[1] .. "." .. row[2] .. " offset")
end

H.eq(ffi.sizeof(ffi.new("struct MxOuter")), 24, "instance sizeof")
H.eq(ffi.sizeof(ffi.new("int[3]")), 12, "array instance sizeof")
H.eq(ffi.alignof(ffi.typeof("struct MxPacked")), 1,
     "packed type alignof")

print("ffi/476_ffi_layout_matrix ok")
