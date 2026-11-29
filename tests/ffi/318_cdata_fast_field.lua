-- ffi/318_cdata_fast_field.lua -- numeric struct/union field gets and sets
-- through the VM fast paths, with aggregate/bitfield/8-byte fallbacks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef enum { E318_A = 1, E318_B = 7 } E318;
typedef struct {
  int i;
  double d;
  float f;
  _Bool b;
  E318 e;
  int64_t big;
  unsigned u : 3;
  struct { int y; } inner;
  int arr[2];
} S318;
typedef union { int i; double d; } U318;
]]

local was_on = jit.status()
jit.off()

local s = ffi.new("S318")
H.eq(s.i, 0, "zero int")
H.eq(s.d, 0.0, "zero double")

s.i = 42
s.d = 1.5
s.f = 2.25
s.b = true
s.e = 7
s.big = 9
s.u = 5
s.inner.y = 11
s.arr[0], s.arr[1] = 3, 4
H.eq(s.i, 42, "int")
H.eq(s.d, 1.5, "double")
H.eq(s.f, 2.25, "float")
H.eq(s.b, true, "bool")
H.eq(s.e, 7, "enum")
H.eq(tonumber(s.big), 9, "int64 fallback")
H.eq(s.u, 5, "bitfield")
H.eq(s.inner.y, 11, "nested field")
H.eq(s.arr[0], 3, "array member 0")
H.eq(s.arr[1], 4, "array member 1")

-- C conversions and truth rules.
s.i = 3.9
s.d = 2
s.f = 3
s.b = -1
s.e = -1
s.u = 7
H.eq(s.i, 3, "int truncation")
H.eq(s.d, 2.0, "double integer")
H.eq(s.f, 3.0, "float integer")
H.eq(s.b, true, "bool negative")
H.eq(s.e, 4294967295, "enum unsigned view")
H.eq(s.u, 7, "bitfield 7")

-- Bitfield width truncates; the fallback is correct.
local s2 = ffi.new("S318")
s2.u = 8
H.eq(s2.u, 0, "bitfield width truncation")

-- Dynamic string keys use the same field lookup.
H.eq(s["i"], 3, "dynamic field read")
s["i"] = 13
H.eq(s.i, 13, "dynamic field write")

-- Pointer-to-struct fields and NULL errors.
local p = ffi.cast("S318 *", s)
p.i = 21
p.d = 2.5
H.eq(p.i, 21, "pointer field")
H.eq(p.d, 2.5, "pointer double")
H.raises(function () return ffi.cast("S318 *", 0).i end, "NULL pointer")
H.raises(function () ffi.cast("S318 *", 0).i = 1 end, "NULL pointer")

-- Unions share the first offset.
local u = ffi.new("U318")
u.i = 1
H.eq(u.i, 1, "union int")
u.d = 2.5
H.eq(u.d, 2.5, "union double")

-- Missing fields and aggregate fields keep the regular path.
H.raises(function () return s.missing end, "no member")
H.raises(function () s.missing = 1 end, "no member")
H.check(s.inner ~= nil, "struct field reference")
H.check(s.arr ~= nil, "array field reference")

-- A cdata scalar value falls back to the regular conversion.
local scalar = ffi.new("int", 17)
s.i = scalar
H.eq(s.i, 17, "cdata scalar field write")

-- Alternating cached fields and different struct objects stay correct.
local s3 = ffi.new("S318")
s3.i, s3.d = 101, 3.5
s.i, s.d = 202, 4.5
H.eq(s.i, 202, "cached field a")
H.eq(s.d, 4.5, "cached field b")
H.eq(s3.i, 101, "cache is per type")
H.eq(s3.d, 3.5, "cache is per active field")
s.d, s.i = 6.5, 303
H.eq(s.d, 6.5, "alternating read a")
H.eq(s.i, 303, "alternating read b")
H.eq(s3.d, 3.5, "alternating keeps other object")

-- Interpreted loops exercise the hook for reads and writes.
local total = 0
for i = 1, 100 do s.i = i; total = total + s.i end
H.eq(total, 5050, "field loop")

if was_on then jit.on() else jit.off() end
print("ffi/318_cdata_fast_field ok")
