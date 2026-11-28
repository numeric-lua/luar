-- ffi/316_cdata_fast_index.lua -- the VM fast path for numeric cdata
-- array/pointer reads must keep the exact FFI semantics and fallbacks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; } S316;
typedef enum { E316_A = 1, E316_B = 7 } E316;
]]

-- Single reads and an interpreted loop exercise both the hook and the
-- regular cdata_index fallback (jit.off keeps J2 helpers out of the way).
local was_on = jit.status()
jit.off()

local i8 = ffi.new("int8_t[3]", {-1, 2, 127})
H.eq(i8[0], -1, "int8 signed")
H.eq(i8[2], 127, "int8 max")

local u16 = ffi.new("uint16_t[2]", {0, 65535})
H.eq(u16[1], 65535, "uint16")

local i32 = ffi.new("int32_t[3]", {1, -2, 3})
H.eq(i32[1], -2, "int32")
H.eq(i32[2], 3, "int32 tail")

local f32 = ffi.new("float[2]", {1.5, -2.25})
H.eq(f32[0], 1.5, "float32")
H.eq(f32[1], -2.25, "float32 negative")

local f64 = ffi.new("double[2]", {0.5, -1.75})
H.eq(f64[0], 0.5, "double")
H.eq(f64[1], -1.75, "double negative")

local bools = ffi.new("_Bool[3]", {true, false, true})
H.eq(bools[0], true, "bool true")
H.eq(bools[1], false, "bool false")

local enums = ffi.new("E316[2]", {1, 7})
H.eq(enums[0], 1, "enum 1")
H.eq(enums[1], 7, "enum 7")

-- 8-byte elements stay on the cdata-scalar fallback.
local i64 = ffi.new("int64_t[2]", {1, -2})
H.eq(tonumber(i64[0]), 1, "int64 1")
H.eq(tonumber(i64[1]), -2, "int64 2")

-- Pointers use the same fast path; NULL and bounds stay on the error path.
local p = ffi.cast("int32_t *", i32)
H.eq(p[0], 1, "pointer 0")
H.eq(p[1], -2, "pointer 1")
H.raises(function () return i32[3] end, "out of bounds")
H.raises(function () return i32[-1] end, "out of bounds")
H.raises(function () return ffi.cast("int32_t *", 0)[0] end, "NULL pointer")

-- Non-array kinds and metatypes are untouched.
H.raises(function () return ffi.new("int32_t", 1)[0] end, "cannot be indexed")

local s = ffi.new("S316")
ffi.metatype("S316", { __index = function (_, k) return "meta:" .. k end })
H.eq(s[42], "meta:42", "scalar metatype numeric index")
H.eq(s.x, 0, "struct field")
s.x = 5
H.eq(s.x, 5, "struct field write")

-- Writes do not use the read hook.
i32[0] = 9
H.eq(i32[0], 9, "array write/read")

-- A loop with jit.off still uses the hook per read.
local sum = 0
for i = 0, 2 do sum = sum + i32[i] end
H.eq(sum, 10, "interpreted loop sum")

if was_on then jit.on() else jit.off() end
print("ffi/316_cdata_fast_index ok")
