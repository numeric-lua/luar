-- diff-ffi/packed_by_value.lua -- integer packed aggregate layout.
--
-- The by-value calls are covered by ffi/406_packed_by_value instead: LuaJIT
-- 2.1 release builds pass packed aggregates with a different (broken) ABI, so
-- cross-version differential output is not stable.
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
