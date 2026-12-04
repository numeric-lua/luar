-- ffi/453_ffi_call_cdata_args.lua -- cdata scalar arguments at call-size
-- boundaries.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_sum8 (int, int, int, int, int, int, int, int);
int helper_sum9 (int, int, int, int, int, int, int, int, int);
int helper_sum16 (int, int, int, int, int, int, int, int,
                  int, int, int, int, int, int, int, int);
]]

local function i64 (n) return ffi.cast("int64_t", n) end
local function u64 (n) return ffi.cast("uint64_t", n) end
local function b (v) return ffi.cast("_Bool", v) end
local function i8 (n) return ffi.cast("int8_t", n) end

do
  H.eq(lib.helper_sum8(i64(1), i64(2), i64(3), i64(4),
                       i64(5), i64(6), i64(7), i64(8)),
       36, "int64 arguments")
end

do
  H.eq(lib.helper_sum9(u64(1), u64(2), u64(3), u64(4), u64(5),
                       u64(6), u64(7), u64(8), u64(9)),
       45, "uint64 arguments")
end

do
  H.eq(lib.helper_sum8(b(true), b(false), b(true), b(false),
                       b(true), b(false), b(true), b(false)),
       4, "bool arguments")
end

do
  H.eq(lib.helper_sum16(i8(1), i8(2), i8(3), i8(4), i8(5), i8(6), i8(7),
                        i8(8), i8(9), i8(10), i8(11), i8(12), i8(13), i8(14),
                        i8(15), i8(16)),
       136, "int8 sixteen arguments")
end

do
  H.raises(function ()
    lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, {})
  end, "cannot convert")
  H.eq(lib.helper_sum9(1, 2, 3, 4, 5, 6, 7, 8, 9), 45,
       "cdata arguments recovery")
end

print("ffi/453_ffi_call_cdata_args ok")
