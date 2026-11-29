-- ffi/317_cdata_fast_write.lua -- numeric writes to cdata arrays/pointers
-- through the VM fast path must match the regular FFI conversions.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef struct { int x; } S317;
typedef enum { E317_A = 1 } E317;
]]

local was_on = jit.status()
jit.off()

-- Narrow widths truncate like a C assignment.
local i8 = ffi.new("int8_t[2]")
i8[0], i8[1] = -1, 300
H.eq(i8[0], -1, "int8 -1")
H.eq(i8[1], 44, "int8 truncation")

local u8 = ffi.new("uint8_t[2]")
u8[0], u8[1] = -1, 300
H.eq(u8[0], 255, "uint8 -1")
H.eq(u8[1], 44, "uint8 truncation")

local i16 = ffi.new("int16_t[2]")
i16[0], i16[1] = -2, 70000
H.eq(i16[0], -2, "int16")
H.eq(i16[1], 4464, "int16 truncation")

-- Lua floats truncate towards zero for integer destinations.
local i32 = ffi.new("int32_t[3]")
i32[0], i32[1] = 3.9, -2.9
H.eq(i32[0], 3, "int32 float truncation")
H.eq(i32[1], -2, "int32 negative truncation")

-- Float/double destinations accept numbers and booleans.
local f32 = ffi.new("float[2]")
f32[0], f32[1] = 1.5, true
H.eq(f32[0], 1.5, "float32")
H.eq(f32[1], 1.0, "float32 boolean")

local f64 = ffi.new("double[2]")
f64[0], f64[1] = 3, false
H.eq(f64[0], 3.0, "double integer")
H.eq(f64[1], 0.0, "double boolean")

-- C truth normalization for _Bool, including NaN and negative values.
local bools = ffi.new("_Bool[3]")
bools[0], bools[1], bools[2] = 0.0, -3, 0 / 0
H.eq(bools[0], false, "bool zero")
H.eq(bools[1], true, "bool negative")
H.eq(bools[2], true, "bool NaN")

-- Enums use the unsigned 32-bit view.
local enums = ffi.new("E317[2]")
enums[0], enums[1] = -1, 1.9
H.eq(enums[0], 4294967295, "enum -1")
H.eq(enums[1], 1, "enum truncation")

-- Pointers share the fast path.
local p = ffi.cast("int32_t *", i32)
p[0] = 7
H.eq(p[0], 7, "pointer write")

-- Errors and non-scalar values stay on the regular path.
H.raises(function () i32[3] = 1 end, "out of bounds")
H.raises(function () i32[-1] = 1 end, "out of bounds")
H.raises(function () ffi.cast("int32_t *", 0)[0] = 1 end, "NULL pointer")
H.raises(function () i32[0] = nil end, "cannot convert nil")

local scalar = ffi.new("int32_t", 5)
i32[1] = scalar
H.eq(i32[1], 5, "cdata scalar fallback")

local hits = 0
ffi.metatype("S317", {
  __newindex = function () hits = hits + 1 end,
})
local s = ffi.new("S317")
s[0] = 1
H.eq(hits, 1, "scalar metatype __newindex")

-- An interpreted loop exercises the hook per write.
for i = 0, 2 do i32[i] = i * 2 end
H.eq(i32[0], 0, "loop write 0")
H.eq(i32[1], 2, "loop write 1")
H.eq(i32[2], 4, "loop write 2")

if was_on then jit.on() else jit.off() end
print("ffi/317_cdata_fast_write ok")
