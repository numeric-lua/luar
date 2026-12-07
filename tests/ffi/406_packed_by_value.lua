-- tests/ffi/406_packed_by_value.lua -- packed integer structs by value.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/406_packed_by_value: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")

if ffi.os == "OSX" and ffi.arch == "arm64" then
  print("ffi/406_packed_by_value: skipped (packed by-value ABI unsupported on macOS ARM64)")
  return
end
local helper = S.helper()

ffi.cdef[[
#pragma pack(push, 1)
typedef struct { char c; int i; } packed_pair_t;
typedef struct { char a; short b; int c; } packed_triple_t;
typedef struct { char c; double d; } packed_mixed_t;
#pragma pack(pop)

packed_pair_t helper_packed_pair_add (packed_pair_t p, int k);
packed_triple_t helper_packed_triple_add (packed_triple_t p, int k);
packed_mixed_t helper_packed_mixed_shift (packed_mixed_t p, double k);
]]

-- Layout and the pragma must agree with the C helper.
H.eq(ffi.sizeof("packed_pair_t"), 5)
H.eq(ffi.offsetof("packed_pair_t", "i"), 1)
H.eq(ffi.sizeof("packed_triple_t"), 7)
H.eq(ffi.offsetof("packed_triple_t", "b"), 1)
H.eq(ffi.offsetof("packed_triple_t", "c"), 3)

local pair = ffi.new("packed_pair_t")
pair.c = 2
pair.i = 40
local added = helper.helper_packed_pair_add(pair, 3)
H.eq(added.c, 5)
H.eq(added.i, 43)
H.eq(pair.c, 2, "arguments are passed by value")

local triple = ffi.new("packed_triple_t")
triple.a = 1
triple.b = 2
triple.c = 3
local tripled = helper.helper_packed_triple_add(triple, 10)
H.eq(tripled.a, 11)
H.eq(tripled.b, 12)
H.eq(tripled.c, 13)

-- Packed aggregates with floating members are rejected with a clear error
-- instead of crashing; LuaJIT accepts some of these shapes.
local mixed = ffi.new("packed_mixed_t")
mixed.c = 65
mixed.d = 1.5
H.raises(function () helper.helper_packed_mixed_shift(mixed, 2.5) end,
         "must be passed by pointer")

print("ffi/406_packed_by_value ok")
