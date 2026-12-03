-- diff-ffi/typedefs.lua -- typedef chains and function pointer types.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
typedef int integer_t;
typedef integer_t number_t;
typedef number_t *number_ptr;
typedef int (*binary_fn)(int, int);
typedef int pair_t[2];
struct holder { number_ptr value; binary_fn callback; pair_t pair; };
]]
print(n(ffi.sizeof("integer_t")))
print(n(ffi.sizeof("number_ptr")))
print(n(ffi.sizeof("binary_fn")))
print(n(ffi.sizeof("pair_t")))
print(n(ffi.offsetof("struct holder", "callback")))
print(b(ffi.istype("integer_t", ffi.new("number_t", 3))))
print(b(ffi.istype("number_ptr", ffi.new("number_ptr"))))

local holder = ffi.new("struct holder")
holder.pair[0] = 4
holder.pair[1] = 5
print(n(holder.pair[0] + holder.pair[1]))
local callback = ffi.cast("binary_fn", function (a, c) return a * c end)
holder.callback = callback
print(n(holder.callback(6, 7)))
