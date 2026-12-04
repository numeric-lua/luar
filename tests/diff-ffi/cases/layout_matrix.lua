-- diff-ffi/layout_matrix.lua -- sizeof/alignof/offsetof matrix for scalars,
-- arrays, nested structs and unions, packed structs and pointers.
-- Flexible array members are deliberately not part of this matrix.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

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

local types = {
  "char", "short", "int", "long", "long long", "float", "double",
  "bool",
  "void *", "char *", "int *", "double *", "struct MxNested *",
  "int (*)(int)", "void (*)(void)",
  "int[3]", "int[2][3]", "char[17]", "double[5]",
  "struct MxNested[2]", "MxInt3", "MxNested2",
  "struct MxNested", "union MxUnion", "struct MxOuter", "struct MxDeep",
  "struct MxArrayNest", "union MxNestedUnion", "union MxUnionArr",
  "struct MxPacked", "struct MxPackedNest", "struct MxPacked2",
  "struct MxPack2", "struct MxPragma1", "struct MxPragmaPair",
}
for _, t in ipairs(types) do
  print("size", t, n(ffi.sizeof(t)), n(ffi.alignof(t)))
end

local offsets = {
  {"struct MxOuter", "c"}, {"struct MxOuter", "n"},
  {"struct MxOuter", "u"},
  {"struct MxDeep", "o"}, {"struct MxDeep", "tail"},
  {"struct MxArrayNest", "items"}, {"struct MxArrayNest", "tail"},
  {"union MxNestedUnion", "n"}, {"union MxNestedUnion", "pair"},
  {"struct MxPacked", "c"}, {"struct MxPacked", "i"},
  {"struct MxPacked", "d"},
  {"struct MxPackedNest", "c"}, {"struct MxPackedNest", "n"},
  {"struct MxPacked2", "c"}, {"struct MxPacked2", "s"},
  {"struct MxPacked2", "i"},
  {"struct MxPack2", "c"}, {"struct MxPack2", "i"},
  {"struct MxPack2", "d"},
  {"struct MxPragma1", "c"}, {"struct MxPragma1", "n"},
  {"struct MxPragma1", "d"},
}
for _, o in ipairs(offsets) do
  print("offset", o[1], o[2], n(ffi.offsetof(o[1], o[2])))
end

print("instance", n(ffi.sizeof(ffi.new("struct MxOuter"))),
      n(ffi.sizeof(ffi.new("int[3]"))))
