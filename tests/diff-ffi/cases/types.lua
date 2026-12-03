-- diff-ffi/types.lua -- typeof/istype/casts and pointer arithmetic.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
struct pair { int a; int b; };
typedef struct pair pair_t;
]]
local pair_t = ffi.typeof("struct pair")
local pair2_t = ffi.typeof("pair_t")
print(b(pair_t == pair2_t))
print(b(ffi.istype("struct pair", ffi.new("pair_t"))))
print(b(ffi.istype("int", 1)))
print(b(ffi.istype("int", ffi.new("int", 1))))
print(n(ffi.sizeof(ffi.typeof("int[5]"))))
print(n(ffi.sizeof(ffi.typeof("struct pair"))))

local arr = ffi.new("int[5]", { 1, 2, 3, 4, 5 })
local p = arr
print(n(p[0]) .. n(p[4]))
p = p + 2
print(n(p[0]))
p = p - 1
print(n(p[0]))
print(b(p == arr + 1))
print(b(ffi.NULL == nil))
local q = ffi.cast("void *", nil)
print(b(q == ffi.NULL))

local c = ffi.cast("const char *", "abc")
print(ffi.string(c))
print(n(ffi.sizeof(c)))
