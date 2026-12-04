-- diff-ffi/cdef_layout.lua -- packing, alignment and anonymous members.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
#pragma pack(push, 1)
struct packed_pair { char c; int i; };
#pragma pack(pop)
struct aligned_pair { char c; double d; };
struct nested {
  struct { int x; int y; };
  union { int as_int; float as_float; };
};
]]
print(n(ffi.sizeof("struct packed_pair")))
print(n(ffi.offsetof("struct packed_pair", "i")))
print(n(ffi.sizeof("struct aligned_pair")))
print(n(ffi.offsetof("struct aligned_pair", "d")))
print(ffi.offsetof("struct aligned_pair", "missing") == nil)
print(n(ffi.sizeof("struct nested")))
local value = ffi.new("struct nested")
value.x = 3
value.y = 4
value.as_int = 5
print(n(value.x + value.y + value.as_int))
