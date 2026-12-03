-- diff-ffi/packed_by_value.lua -- integer packed aggregates by value.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function c (v) return string.char(v) end

local helper_path = os.getenv("DIFF_FFI_HELPER")
if not helper_path then
  print("no-helper")
  return
end

ffi.cdef[[
#pragma pack(push, 1)
typedef struct { char c; int i; } packed_pair;
typedef struct { char a; short b; int c; } packed_triple;
#pragma pack(pop)
packed_pair packed_pair_add (packed_pair p, int k);
packed_triple packed_triple_add (packed_triple p, int k);
]]
local helper = ffi.load(helper_path)

print(n(ffi.sizeof("packed_pair")), n(ffi.offsetof("packed_pair", "i")))
print(n(ffi.sizeof("packed_triple")), n(ffi.offsetof("packed_triple", "c")))

local pair = ffi.new("packed_pair")
pair.c = 2
pair.i = 40
local added = helper.packed_pair_add(pair, 3)
print(c(added.c), n(added.i), c(pair.c), n(pair.i))

local triple = ffi.new("packed_triple")
triple.a = 1
triple.b = 2
triple.c = 3
local tripled = helper.packed_triple_add(triple, 10)
print(c(tripled.a), n(tripled.b), n(tripled.c))
