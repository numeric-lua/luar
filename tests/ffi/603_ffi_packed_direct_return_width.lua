-- ffi/603_ffi_packed_direct_return_width.lua -- direct packed results are
-- narrowed to the declared C width.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F603P { char c; int i; } __attribute__((packed));
typedef unsigned int f603_u32;
typedef signed char f603_i8;
]]

local p = ffi.new("struct F603P", {1, 2})

do
  local f = ffi.callback("int (struct F603P)", function () return 4294967297 end)
  H.eq(f(p), 1, "int32 truncation")
end

do
  local f = ffi.callback("f603_u32 (struct F603P)",
                         function () return 4294967297 end)
  H.eq(f(p), 1, "uint32 truncation")
end

do
  local f = ffi.callback("f603_i8 (struct F603P)", function () return 257 end)
  H.eq(f(p), 1, "int8 truncation")
end

do
  local f = ffi.callback("_Bool (struct F603P)", function () return 256 end)
  H.eq(f(p), 1, "bool normalization")
end

do
  local f = ffi.callback("float (struct F603P)", function () return 1.1 end)
  H.eq(f(p), tonumber(ffi.cast("float", 1.1)), "float rounding")
end

print("ffi/603_ffi_packed_direct_return_width ok")
