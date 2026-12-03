-- diff-ffi/struct_abi.lua -- SSE, GP and memory-class structs by value.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function f (v) return string.format("%.1f", tonumber(v)) end

local helper_path = os.getenv("DIFF_FFI_HELPER")
if not helper_path then
  print("no-helper")
  return
end

ffi.cdef[[
typedef struct { float a; float b; } pair_float;
typedef struct { float a; float b; float c; } triple_float;
typedef struct { double a; int b; } mixed16;
typedef struct { int a; int b; int c; } triple_int;
typedef struct { char c; } single_char;
typedef struct { double a; double b; double c; } big24;
pair_float pair_float_add (pair_float p, float k);
triple_float triple_float_sum (triple_float p, float k);
mixed16 mixed16_add (mixed16 p, int k);
triple_int triple_int_sum (triple_int p, int k);
single_char single_char_next (single_char p);
big24 big24_scale (big24 p, double k);
]]
local helper = ffi.load(helper_path)

local floats = helper.pair_float_add(ffi.new("pair_float", {a = 1.5, b = 2.5}), 1)
print(f(floats.a) .. "," .. f(floats.b))

local triple = helper.triple_float_sum(
  ffi.new("triple_float", {a = 1, b = 2, c = 3}), 0.5)
print(f(triple.a) .. "," .. f(triple.b) .. "," .. f(triple.c))

local mixed = helper.mixed16_add(ffi.new("mixed16", {a = 2.5, b = 4}), 3)
print(f(mixed.a) .. "," .. n(mixed.b))

local ints = helper.triple_int_sum(ffi.new("triple_int", {a = 1, b = 2, c = 3}), 10)
print(n(ints.a) .. "," .. n(ints.b) .. "," .. n(ints.c))

local character = helper.single_char_next(ffi.new("single_char", {c = 65}))
print(string.char(character.c))

local big = helper.big24_scale(
  ffi.new("big24", {a = 1.5, b = 2.5, c = 3.5}), 2)
print(f(big.a) .. "," .. f(big.b) .. "," .. f(big.c))
