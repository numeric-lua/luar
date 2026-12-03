-- diff-ffi/struct_by_value.lua -- struct arguments and returns through C.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function f (v) return string.format("%.2f", tonumber(v)) end

local helper_path = os.getenv("DIFF_FFI_HELPER")
if not helper_path then
  print("no-helper")
  return
end

ffi.cdef[[
typedef struct { int a; int b; } pair_int;
typedef struct { double x; double y; } pair_double;
typedef struct { int a; double b; } mixed;
typedef struct { char c; int i; } packed_pair;
pair_int pair_int_add (pair_int p, int k);
pair_double pair_double_scale (pair_double p, double k);
mixed mixed_swap (mixed m);
packed_pair packed_pair_add (packed_pair p, int k);
int pair_int_sum (pair_int p);
]]
local helper = ffi.load(helper_path)

local pair = ffi.new("pair_int", { a = 2, b = 3 })
local added = helper.pair_int_add(pair, 10)
print(n(added.a) .. "," .. n(added.b))
print(n(helper.pair_int_sum(pair)))

local doubles = ffi.new("pair_double", { x = 1.5, y = 2.5 })
local scaled = helper.pair_double_scale(doubles, 2)
print(f(scaled.x) .. "," .. f(scaled.y))

local mixed = ffi.new("mixed", { a = 7, b = 9.5 })
local swapped = helper.mixed_swap(mixed)
print(n(swapped.a) .. "," .. f(swapped.b))

-- Packed structs passed by value crash both LuaJIT and Luar on this shape
-- (char + int, five bytes), so the comparison stops at layout queries and
-- leaves by-value packed calls out of the guard.  See doc/compatibility.md.
print(n(ffi.sizeof("packed_pair")))
print(n(ffi.offsetof("packed_pair", "i")))
