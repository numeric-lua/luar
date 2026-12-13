-- ffi/604_ffi_packed_direct_return_width2.lua -- remaining integer widths.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F604P { char c; int i; } __attribute__((packed));
typedef short f604_i16;
typedef unsigned short f604_u16;
]]

local p = ffi.new("struct F604P", {1, 2})

do
  local f = ffi.callback("f604_i16 (struct F604P)", function () return 65537 end)
  H.eq(f(p), 1, "int16 truncation")
end

do
  local f = ffi.callback("f604_u16 (struct F604P)", function () return 65537 end)
  H.eq(f(p), 1, "uint16 truncation")
end

do
  local f = ffi.callback("long long (struct F604P)",
                         function () return 4294967297 end)
  H.eq(f(p), 4294967297, "int64 preserved")
end

do
  local f = ffi.callback("signed char (struct F604P)", function () return -1 end)
  H.eq(f(p), -1, "int8 sign")
end

do
  local f = ffi.callback("unsigned char (struct F604P)",
                         function () return 257 end)
  H.eq(f(p), 1, "uint8 truncation")
end

print("ffi/604_ffi_packed_direct_return_width2 ok")
